import { readFileSync } from "node:fs";

export function isPrerelease(tag, version) {
  if (!version || tag !== `v${version}`) {
    throw new Error(`Expected tag v${version} from package.json, received ${tag}`);
  }
  return version.split("+", 1)[0].includes("-");
}

if (import.meta.main) {
  const { version } = JSON.parse(readFileSync("package.json", "utf8"));
  console.log(`prerelease=${isPrerelease(process.env.GITHUB_REF_NAME, version)}`);
}
