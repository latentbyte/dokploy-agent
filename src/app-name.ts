// Dokploy names the swarm service, container, Traefik file and registry repo
// after appName. Without one it invents faker words (app-hack-online-panel-x7b883),
// which makes containers and images impossible to map back to a project.

// Dokploy appends -<6 chars> and caps appName at 63
const MAX_BASE_LENGTH = 56;

export function slugAppName(name: string): string {
	return name
		.toLowerCase()
		.replace(/[^a-z0-9-]+/g, "-")
		.replace(/-+/g, "-")
		.slice(0, MAX_BASE_LENGTH)
		.replace(/^-+|-+$/g, "");
}

// fill appName from name on create endpoints when the caller left it out
export function defaultAppName(opts: Record<string, unknown>): void {
	if (opts.appName != null && opts.appName !== "") return;
	if (typeof opts.name !== "string") return;
	const slug = slugAppName(opts.name);
	if (slug) opts.appName = slug;
}
