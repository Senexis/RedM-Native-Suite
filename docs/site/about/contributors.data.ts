// Reads the contributors of both Native Suite repositories from GitHub when the site is built. A
// failed request leaves its repository out, so the site still builds offline.
import { defineLoader } from "vitepress";

export interface Contributor {
    login: string;
    avatar: string;
    url: string;
    contributions: number;
}

declare const data: Contributor[];
export { data };

const repositories = ["Senexis/RedM-Native-Suite", "Senexis/RedM-Native-Suite"];

// Accounts that are not people, such as the account of AI co-authored commits
const excluded = new Set(["claude"]);

export default defineLoader({
    async load(): Promise<Contributor[]> {
        const headers: Record<string, string> = { Accept: "application/vnd.github+json", "User-Agent": "native-shop-docs" };
        if (process.env.GITHUB_TOKEN) headers.Authorization = `Bearer ${process.env.GITHUB_TOKEN}`;

        const byLogin = new Map<string, Contributor>();
        for (const repository of repositories) {
            try {
                const response = await fetch(`https://api.github.com/repos/${repository}/contributors?per_page=100`, { headers });
                if (!response.ok) throw new Error(`HTTP ${response.status}`);

                for (const entry of await response.json()) {
                    if (entry.type !== "User" || excluded.has(entry.login.toLowerCase())) continue;

                    const known = byLogin.get(entry.login);
                    if (known) {
                        known.contributions += entry.contributions;
                    } else {
                        byLogin.set(entry.login, {
                            login: entry.login,
                            avatar: entry.avatar_url,
                            url: entry.html_url,
                            contributions: entry.contributions,
                        });
                    }
                }
            } catch (error) {
                console.warn(`Contributors of ${repository} could not be read: ${error}`);
            }
        }

        return [...byLogin.values()].sort((first, second) => second.contributions - first.contributions);
    },
});
