import { cp, mkdir, readFile, writeFile } from "node:fs/promises";

const marker = "<!-- SUPABASE_CONFIG -->";
const projectUrl = process.env.SUPABASE_URL?.trim();
const publishableKey = process.env.SUPABASE_PUBLISHABLE_KEY?.trim();

if (!projectUrl || !publishableKey) {
  throw new Error("Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY in the GitHub Pages environment.");
}

let parsedUrl;
try {
  parsedUrl = new URL(projectUrl);
} catch {
  throw new Error("SUPABASE_URL must be a valid HTTPS Supabase Project URL.");
}

if (parsedUrl.protocol !== "https:" || !parsedUrl.hostname.endsWith(".supabase.co") || parsedUrl.pathname !== "/" || parsedUrl.search || parsedUrl.hash) {
  throw new Error("SUPABASE_URL must be the HTTPS project root, such as https://project-ref.supabase.co.");
}
if (!publishableKey.startsWith("sb_publishable_")) {
  throw new Error("SUPABASE_PUBLISHABLE_KEY must be a Supabase publishable key; secret and service-role keys are not accepted.");
}

const source = await readFile(new URL("../index.html", import.meta.url), "utf8");
if (source.split(marker).length !== 2) {
  throw new Error("Expected exactly one Supabase build configuration marker in index.html.");
}

const config = JSON.stringify({ url: parsedUrl.origin, publishableKey })
  .replaceAll("<", "\\u003c")
  .replaceAll(">", "\\u003e")
  .replaceAll("&", "\\u0026");
const output = source.replace(marker, `<script>window.__KONTRAK_SUPABASE_CONFIG__ = ${config};</script>`);
await mkdir(new URL("../dist/", import.meta.url), { recursive: true });
await writeFile(new URL("../dist/index.html", import.meta.url), output, "utf8");
const favicon = await readFile(new URL("../favicon.svg", import.meta.url), "utf8");
await writeFile(new URL("../dist/favicon.svg", import.meta.url), favicon, "utf8");
await cp(new URL("../assets/", import.meta.url), new URL("../dist/assets/", import.meta.url), { recursive: true });
console.log("Built dist/index.html, favicon.svg, and static assets with Supabase public configuration.");

