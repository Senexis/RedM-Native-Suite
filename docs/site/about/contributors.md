---
outline: false
---

<script setup>
import { VPTeamMembers } from "vitepress/theme";
import { data as contributors } from "./contributors.data";

const members = contributors.map((contributor) => ({
    avatar: contributor.avatar,
    name: contributor.login,
    title: `${contributor.contributions} ${contributor.contributions === 1 ? "commit" : "commits"}`,
    links: [{ icon: "github", link: contributor.url }],
}));
</script>

# Contributors & Attribution

## Contributors

Everyone who has committed to Native Suite or its first version, read from GitHub each time this
site is built. To join them, see
[Contributing](https://github.com/Senexis/RedM-Native-Suite/blob/main/docs/CONTRIBUTING.md).

<VPTeamMembers v-if="members.length" size="small" :members="members" />
<p v-else>
    See the contributors of
    <a href="https://github.com/Senexis/RedM-Native-Suite/graphs/contributors">Native Suite</a>
    on GitHub.
</p>

## Attribution

Native Suite builds on the research and work of others:

- [aaron1a12's Research](https://github.com/aaron1a12/wild/)
- [alloc8or's Native DB](https://alloc8or.re/rdr3/nativedb/)
- [femga's RDR3 Discoveries](https://github.com/femga/rdr3_discoveries/)
- [gottfriedleibniz's DataView implementation](https://github.com/gottfriedleibniz)
- [MagnarRDC](https://x.com/magnarrdc)'s Support
- [VORPCORE's Research](https://github.com/VORPCORE/vorp_core/)
- [VitePress](https://vitepress.dev/), the documentation website
- [Vue's Reactivity](https://vuejs.org/guide/extras/reactivity-in-depth.html), the model for stores and bound rows

### Examples

- [txAdmin's In-Game Menu](https://github.com/citizenfx/txAdmin/tree/master/resource/menu) by the
  Cfx.re team, the model for the admin menu example, and txAdmin's warnings, bans, notes,
  whitelist requests and resources
- [VORPCORE's vorp_admin](https://github.com/VORPCORE/vorp_admin), the model for the admin menu
  example's toggles, Guarma, the trolls, Send Back, reports and the developer tools
- [Rexshack-RedM's rsg-adminmenu](https://github.com/Rexshack-RedM/rsg-adminmenu), the model for
  the admin menu example's staff messages, the weather, time and wind, player blips, saved places,
  recording positions, the animation tester, hashes and the Haunt, Jump Scare, Buck Off and
  Everyone Attacks trolls
- [qbcore-redm's qbr-adminmenu](https://github.com/qbcore-redm/qbr-adminmenu), the model for the
  admin menu example's Ride Along, refilling ammo and showing your position on screen
- [femga's RDR3 Discoveries](https://github.com/femga/rdr3_discoveries/), for the world states
  example's map piece names and the map piece and door positions, and the admin menu example's
  weapon, horse and vehicle model names
- [kibook's RedM IPLs](https://github.com/kibook/redm-ipls), for checking the world states
  example's search for missing map pieces
