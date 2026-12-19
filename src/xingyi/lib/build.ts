/**
 * Page identity. Keep in sync with <meta name="xingyi-build"> in index.html.
 *
 * The PowerShell agent (CU 57 "page lock") reads those meta tags from the bytes it is about to serve and
 * refuses any page that is older than the page built into the agent, or that has no host/slave role cards.
 * The badge in the lobby header shows the same number, so you can see at a glance that two PCs show the same page.
 */
export const BUILD = 57;
