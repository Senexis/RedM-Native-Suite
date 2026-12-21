r"""Resolve RDR2 UI datastore bindings into trees rooted at the script data root.

Usage: python tools/ui_fields.py <uixml dir> <test paths file> docs/notes/ui-fields
The paths file is every test run with the mock's --ui-paths <file> flag.
The uixml dir is codex-rdr2 export_files of "*\data\ui\*.ymt" with latest=true.
"""
import os, re, sys, glob
import xml.etree.ElementTree as ET
from collections import defaultdict

SRC, RES, OUT = sys.argv[1:4]  # RES: the tests' paths file
MAX_DEPTH = 12

# Newest copy per logical path: update_4 beats data_0.
files = {}
for p in glob.glob(os.path.join(SRC, '**', '*.xml'), recursive=True):
    rel = p.replace('\\', '/')
    m = re.search(r'/data/ui/(.*?)\.ymt\.(?:rbf|pso)\.xml$', rel)
    if not m:
        continue
    logical = m.group(1)
    if logical not in files or 'update_4' in rel:
        files[logical] = p

trees = {}
def load(logical):
    if logical not in trees:
        try:
            with open(files[logical], encoding='utf-8') as fh:
                text = fh.read().replace('<>', '<_>').replace('</>', '</_>')
            text = re.sub(r'<(/?)(\d)', r'<\1_\2', text)
            trees[logical] = ET.fromstring(text.encode('utf-8'))
        except Exception:
            trees[logical] = None
    return trees[logical]

# Widget registry: Template Id -> widget file, plus widget basenames.
widget_of = {}
for logical in files:
    if logical.startswith('widgets.rpf/'):
        widget_of.setdefault(os.path.basename(logical), logical)
by_tail = {}
for logical in files:
    parts = logical.split('/')
    for i in range(1, len(parts)):
        by_tail.setdefault('/'.join(parts[i:]), logical)
for logical in files:
    root = load(logical)
    if root is None or root.find('.//Template') is None:
        continue
    for item in root.iter('Item'):
        name, tmpl = item.find('Name'), item.find('Template')
        if name is None or tmpl is None or tmpl.find('Id') is None:
            continue
        n = (name.text or '').strip()
        target = 'widgets.rpf/' + n if 'widgets.rpf/' + n in files else by_tail.get(n)
        if target:
            widget_of[(tmpl.find('Id').text or '').strip()] = target

def join(ctx, rel):
    """Applies a relative path ('^' climbs one level) to a context path."""
    parts = ctx.split('.') if ctx else []
    rel = rel.strip()
    while rel.startswith('^'):
        rel = rel[1:].lstrip('.')
        if parts:
            parts.pop()
    if rel:
        parts += rel.split('.')
    return '.'.join(parts)

def path_of(el):
    p, t = el.find('Path'), el.find('PathType')
    if p is None or t is None:
        return None
    text = (p.text or '').strip()
    if not text and p.find('pathElements') is not None:
        # Structured form: <Path><pathElements><Item><>CampFunds</></Item>...
        text = '.'.join((''.join(i.itertext())).strip() for i in p.find('pathElements').findall('Item'))
    if not text:
        return None
    return (text, (t.text or '').strip())

def resolve(ctx, path, ptype):
    if ptype == 'PATH_ABSOLUTE':
        return path
    if ptype in ('PATH_RELATIVE', 'RELATIVE'):
        return join(ctx, path) if ctx is not None else '?.' + path
    return None  # PATH_LOCAL targets UI elements, not data

def short(origin):
    return re.sub(r'^(screens|widgets|startup_data|datastore)\.rpf/', r'\1/', origin)

fields = defaultdict(set)   # absolute path -> files binding it
unreached = defaultdict(set)
used_widgets = set()

def walk(el, ctx, origin, stack):
    """Visits a UI element subtree; BindingContext children scope their siblings' subtree."""
    bc = el.find('BindingContext')
    if bc is None or not path_of(bc):
        bc = el.find('BehaviorSet/Behaviors/Item/Context')
    # A BehaviorSet's own Behaviors are its parent's context, applied already
    if (bc is None or not path_of(bc)) and el.tag != 'BehaviorSet':
        bc = el.find('Behaviors/Item/Context')
    if bc is not None and path_of(bc) and el.find('ItemCreator') is None:
        r = resolve(ctx, *path_of(bc))
        if r is not None:
            ctx = r
            fields[ctx].add(origin)
    for child in el:
        if child.tag == 'BindingContext':
            continue
        pt = path_of(child) if child.tag in ('Setup', 'BindingSetup', 'Source') else None
        if pt:
            r = resolve(ctx, *pt)
            if r:
                fields[r].add(origin)
        if child.tag == 'Item' and child.find('ItemCreator') is not None:
            cbc = child.find('BindingContext')
            coll = resolve(ctx, *path_of(cbc)) if cbc is not None and path_of(cbc) else ctx
            if coll:
                fields[coll + '[]'].add(origin)
            dt = child.find('ItemCreator/DefaultType')
            for t in [dt] + list(child.iter('Type')):
                if t is not None and (t.text or '').strip():
                    instance((t.text or '').strip(), (coll + '[]') if coll else None, origin, stack)
            continue
        if child.tag == 'Instancing':
            for inst in child.findall('Item'):
                t = inst.find('Type')
                walk(inst, ctx, origin, stack)
                # The placed widget takes the context its instancing item sets
                ictx = ctx
                ibc = inst.find('Behaviors/Item/Context')
                if ibc is not None and path_of(ibc):
                    ictx = resolve(ctx, *path_of(ibc)) or ctx
                if t is not None and (t.text or '').strip():
                    instance(t.text.strip(), ictx, origin, stack)
            continue
        walk(child, ctx, origin, stack)

def instance(type_id, ctx, origin, stack):
    w = widget_of.get(type_id)
    if not w or w in stack or len(stack) > MAX_DEPTH:
        return
    used_widgets.add(w)
    root = load(w)
    if root is not None:
        walk(root, ctx, origin, stack | {w})

for logical in sorted(files):
    if logical.startswith(('screens.rpf/', 'startup_data.rpf/', 'datastore.rpf/')):
        if logical.startswith('datastore.rpf/credits/'):
            continue
        root = load(logical)
        if root is not None:
            walk(root, '{' + short(logical).replace('.', '_') + '}', logical, frozenset())

# Widgets no screen reaches: record their paths relative to an unknown context.
for logical in sorted(files):
    if logical.startswith('widgets.rpf/') and logical not in used_widgets:
        root = load(logical)
        if root is not None:
            walk(root, '{' + short(logical).replace('.', '_') + '}', logical, frozenset([logical]))

# Repo coverage: the datastore paths the tests write (--ui-paths recordings).
written = set()
with open(RES, encoding='utf-8') as fh:
    for line in fh:
        if line.strip():
            written.add(line.split('\t')[0].strip())
by_head = defaultdict(list)
tails = set()
for w in written:
    parts = w.replace('[]', '').split('.')
    by_head['.'.join(w.split('.')[:2])].append(w)
    for n in range(2, len(parts)):
        tails.add('.'.join(parts[-n:]))

# Code-bound roots: anchor each at the prefix under which most of its relative
# paths appear, in the tests' paths or the UI files' own absolute paths.
def norm(p):
    """Drops list marks and numbered item containers ('row_3', 'Item_0')."""
    return '.'.join(s for s in p.replace('[]', '').split('.')
                    if s and not re.fullmatch(r'.*_\d+|\d+', s))

evidence = defaultdict(set)
for p in list(written) + [f for f in fields if not f.startswith('{')]:
    n = norm(p)
    evidence[n.rsplit('.', 1)[-1]].add(n)

def container(p):
    """The top container of an absolute path: 'ScriptDatastoreRoot.X' or the root itself."""
    parts = p.split('.')
    return '.'.join(parts[:2]) if parts[0] == 'ScriptDatastoreRoot' else parts[0]

# Containers each screen binds by absolute path
home = defaultdict(set)
for f, origins in fields.items():
    if not f.startswith('{'):
        for o in origins:
            home['{' + short(o).replace('.', '_') + '}'].add(container(f))

by_root = defaultdict(list)
for f in list(fields):
    # Unplaced widgets are reusable parts: only screens get an anchor
    if f.startswith(('{screens/', '{startup_data/')) and '}.' in f:
        root, _, rel = f.partition('}.')
        rel = norm(rel.replace('^.', '').replace('^', ''))
        if rel:
            by_root[root + '}'].append((f, rel))

# Names many code-bound screens bind ('TabCount', 'CurrentTab') say nothing about which container
spread = defaultdict(set)
for root, items in by_root.items():
    for _, rel in items:
        spread[rel].add(root)

anchors = {}
for root, items in by_root.items():
    votes = defaultdict(int)
    for f, rel in items:
        found = {e[:-len(rel) - 1] for e in evidence.get(rel.rsplit('.', 1)[-1], ())
                 if e.endswith('.' + rel)}
        # Generic names ('label', 'isVisible') sit under many containers: no vote
        if not found or len(found) > 3:
            continue
        for pre in found:
            # A shared name votes only for a container the screen binds itself
            if len(spread[rel]) > 3 and container(pre) not in home[root]:
                continue
            votes[pre] += 1
    if votes:
        pre, n = max(votes.items(), key=lambda kv: (kv[1], -len(kv[0])))
        # A placed widget's fields can outvote the screen's own: most must agree
        if n >= 2 and n * 4 >= len(items) * 3:
            # A numbered item container ('Item0', 'Poster1') stands for all of them
            pre = '.'.join(re.sub(r'(?<=[A-Za-z])\d+$', '#', s) for s in pre.split('.'))
            anchors[root] = (pre, n, len(items))

for root, (pre, n, count) in anchors.items():
    for f, _ in by_root[root]:
        fields[pre + f[len(root):]] |= fields.pop(f)

GENERIC_WORDS = {'list', 'item', 'items', 'array', 'collection', 'entries', 'data'}

def words(name):
    """Lower-case words of a camelCase / snake_case name, without the list-type words."""
    return {w.lower() for w in re.findall(r'[A-Z]?[a-z]+|[A-Z]+(?![a-z])', name)} - GENERIC_WORDS

def pattern(path):
    """A list item ('x[]') matches 'x[]', an item under the list ('x.row_0') or a numbered sibling container.

    The sibling is '0', '1', ... or a name ending in '_<n>' that shares a word with the list ('Fast_Travel_Location_0' for 'locationList')."""
    segs = []
    for seg in path.split('.'):
        if seg.endswith('[]'):
            name = re.escape(seg[:-2])
            shared = '|'.join(sorted(re.escape(w) for w in words(seg[:-2])))
            sibling = r'\d+' + (r'|(?=[^.]*(?i:%s))[^.]*_\d+' % shared if shared else '')
            segs.append(r'(?:%s\[\]|%s\.[^.]+|%s)' % (name, name, sibling))
        else:
            segs.append(re.escape(seg))
    return re.compile(r'\.'.join(segs) + r'(?:\.|\[|$)')

def covered(path):
    """'✓' when a test writes the path, '≈' when a code-bound path's whole relative path (2+ segments) ends one, else '✗'."""
    if path.startswith('{'):
        rel = [s.replace('[]', '') for s in path.split('.')[1:] if s.replace('[]', '') not in ('', '^')]
        # One segment is a bare name: it matches by name only
        return '≈' if len(rel) > 1 and '.'.join(rel) in tails else '✗'
    parts = path.split('.')
    head = '.'.join(parts[:2])
    pool = by_head.get(head, []) if '[]' not in head else written
    rx = pattern(path)
    return '✓' if any(rx.match(w) for w in pool) else '✗'

# Build nested trees.
tree = lambda: defaultdict(tree)
roots = tree()
for p in fields:
    node = roots
    for part in p.split('.'):
        node = node[part]

def render(node, prefix, depth, lines, stats):
    for key in sorted(node, key=str.lower):
        path = prefix + key
        child = node[key]
        if child:
            lines.append('  ' * depth + key + '/')
            render(child, path + '.', depth + 1, lines, stats)
        else:
            mark = covered(path)
            stats[0] += 1
            stats[1] += mark != '✗'
            used = sorted(short(o) for o in fields.get(path, ()))
            more = f' +{len(used) - 2}' if len(used) > 2 else ''
            lines.append('  ' * depth + f"{mark} {key}  ({', '.join(used[:2])}{more})")

os.makedirs(OUT, exist_ok=True)
index = []
groups = {}
for top in sorted(roots, key=str.lower):
    if top == 'ScriptDatastoreRoot':
        for sub in roots[top]:
            groups['ScriptDatastoreRoot.' + sub] = {sub: roots[top][sub]}
    else:
        groups[top] = {top: roots[top]}

by_file = defaultdict(list)
for name, node in sorted(groups.items(), key=lambda kv: kv[0].lower()):
    lines, stats = [], [0, 0]
    base = 'ScriptDatastoreRoot.' if name.startswith('ScriptDatastoreRoot.') else ''
    render(node, base, 0, lines, stats)
    fname = 'script-root.md' if base else ('relative.md' if name.startswith('{') else 'other-roots.md')
    by_file[fname].append((name, lines, stats))

total = [0, 0]
for fname, sections in by_file.items():
    notes = {
        'other-roots.md': ['Roots outside ScriptDatastoreRoot are the game code’s own datastores (playerInfo, quick_select, ScFeed, ...): the databinding natives write under ScriptDatastoreRoot, so ✗ here is expected.', ''],
        'relative.md': ['Contexts the game code binds: the UI files never anchor these paths, and no test path anchors them either.', ''],
    }
    out = [f'# UI fields: {fname[:-3]}', '', *notes.get(fname, []),
           'Generated by tools/ui_fields.py from the game UI files. ✓ = a test writes this path (a list item `x[]` also matches the tests’ numbered item containers beside the list); ≈ = a code-bound path whose whole relative path (two or more segments) ends a path a test writes; ✗ = no test writes it, and a code-bound field of one segment is never ≈ since only its name could match.', '']
    for name, lines, stats in sections:
        total[0] += stats[0]; total[1] += stats[1]
        out += [f'## {name}  ({stats[1]}/{stats[0]} covered)', '', '```', *lines, '```', '']
        index.append(f'| [{name}]({fname}#{re.sub(r"[^a-z0-9 -]", "", name.lower()).replace(" ", "-")}) | {stats[0]} | {stats[0] - stats[1]} |')
    with open(os.path.join(OUT, fname), 'w', encoding='utf-8', newline='\n') as fh:
        fh.write('\n'.join(out))

with open(os.path.join(OUT, 'README.md'), 'w', encoding='utf-8', newline='\n') as fh:
    fh.write('\n'.join([
        '# UI fields', '',
        f'Every datastore field the game UI files bind, as trees per root container: {total[0]} fields, {total[0] - total[1]} not used by the resources.',
        'Widget bindings are resolved through the screens that place them; `[]` marks a collection item.',
        '`{screens/...}` roots are contexts the game code binds (relative paths the UI files never anchor); `{widgets/...}` roots are widgets no screen places.', '',
        '| Container | Fields | Not covered |', '| --- | --- | --- |', *index, '',
        '## Inferred anchors', '',
        'Code-bound screen contexts placed under the container where most of their paths appear (tests or other screens); their trees above are merged into it. A name more than three screens bind (`TabCount`, `CurrentTab`) counts only toward a container the screen also binds by absolute path.', '',
        '| Screen / widget | Anchored at | Paths matched |', '| --- | --- | --- |',
        *[f'| `{r}` | `{p}` | {n}/{c} |' for r, (p, n, c) in sorted(anchors.items())], '']))
print('files', len(files), 'widgets registered', len(widget_of), 'used', len(used_widgets),
      'fields', total[0], 'uncovered', total[0] - total[1], 'containers', len(groups))
