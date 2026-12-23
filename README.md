# GhostPDL (Ghostscript) WASM built with Emscripten

This package provides a WebAssembly (WASM) build of GhostPDL (Ghostscript). It is built with Emscripten on GitHub Actions.

## Traceability

This project prioritizes supply‑chain traceability and publishes artifacts with npm Package Provenance.

Provenance provides a cryptographically verifiable link from the published package back to:

- the source repository and the exact commit that produced it,
- the GitHub Actions workflow/job that built and published it.

To verify a release, open the npm package page for that version and view its Provenance. Confirm that it references this repository (okathira-dev/ghostpdl-wasm), the exact commit SHA that published the version, and the GitHub Actions workflow defined in .github/workflows/release.yml.

## Installation

```bash
npm install @okathira/ghostpdl-wasm
```

## Example Usage

The Emscripten FS and callMain APIs are exported.

### Basic usage

```js
import loadWASM from "@okathira/ghostpdl-wasm";

const run = async () => {
  // Load WASM
  const Module = await loadWASM();

  // Read the source PDF file
  const buffer = await fetch("./example.pdf").then((res) => res.arrayBuffer());
  Module.FS.writeFile("example.pdf", new Uint8Array(buffer));

  // Convert PDF to PDF (example settings)
  Module.callMain([
    "-sDEVICE=pdfwrite",
    "-dPDFSETTINGS=/ebook",
    "-dNOPAUSE",
    "-dBATCH",
    "-sOutputFile=example_output.pdf",
    "example.pdf",
  ]);

  // Read the output PDF file
  const output = Module.FS.readFile("example_output.pdf", {
    encoding: "binary",
  });

  // Create a downloadable file
  const file = new File([output], "example_output.pdf", {
    type: "application/pdf",
  });

  // Create a download button
  const a = document.createElement("a");
  a.href = URL.createObjectURL(file);
  a.download = file.name;
  a.innerText = "Download File";
  document.body.appendChild(a);

  // List files in the root directory
  console.log(Module.FS.readdir("/"));
};

run();
```

### Build artifacts can be imported directly

```js
import wasm from "@okathira/ghostpdl-wasm/gs.wasm";
import js from "@okathira/ghostpdl-wasm/gs.js"; // the same as `import loadWASM from "@okathira/ghostpdl-wasm";`
```

## TypeScript support

Type definitions ship with the package. Importing `@okathira/ghostpdl-wasm`
provides typed factory and module helpers, including the virtual filesystem
(`Module.FS`) and `Module.callMain` entry point.

The default export matches the factory emitted by Emscripten (`Module`), and
the bundled declarations extend `EmscriptenModule` from `@types/emscripten` to
surface `GhostscriptModule` and `GhostscriptModuleFactory` for reuse in your
own typings when needed.

## Runtime notes

The published artifacts are built with the following key options:

- `EM_LD_FLAGS`: `-sFILESYSTEM=1 -sEXPORTED_RUNTIME_METHODS=FS,callMain -sMODULARIZE=1 -sEXPORT_ES6=1 -sINVOKE_RUN=0 -sALLOW_MEMORY_GROWTH=1 -sBINARYEN_EXTRA_PASSES=...`
- `GS_CONFIGURE_FLAGS`: `--disable-contrib --disable-cups --disable-dbus --disable-fontconfig --disable-gtk --without-libpaper --without-libidn --without-pdftoraster --without-ijs --without-x --with-drivers=BMP,JPEG,PNG,PS,TIFF`

In short, `Module.FS` and `Module.callMain` are preserved for the usage shown above, and Ghostscript drivers are limited to the listed file-output devices.

## Build and test

Use Node.js 24, npm, Git and Docker with BuildKit and Linux containers.
On Windows, check out the submodule with LF line endings.

```sh
git -c core.autocrlf=false submodule update --init --depth 1
npm ci
npm run build:docker
npm test
npm pack --dry-run
```

Docker generates the configure script with Autoconf and Automake, then
builds only the Ghostscript target with the SDK pinned in the Dockerfile.
It exports `dist/gs.js` and `dist/gs.wasm`. The same commands run on pull
requests and release tags. Releases reuse the tested artifacts.

The tests check TypeScript consumers, both JS entry points and the runtime
version. They convert PostScript to PDF, rewrite that PDF, render it to PNG
and check the dimensions and sample pixels.

For a native Linux build with the matching Emscripten SDK, Autoconf,
Automake and Make available, run `npm run build` instead of the Docker build.
To compare a second optimization pass, run `npm run optimize:docker` after
building. This writes `dist/gs.binaryen.wasm` using the SDK's wasm-opt.

## Dependency updates

Git stores a commit for the GhostPDL submodule. `ghostpdl.version` records
the corresponding release number. To stage both for a specific newer
release, use Bash and the version as spelled by Artifex, for example:

```sh
bash scripts/update-ghostpdl.sh 10.08.1
```

With no argument the script uses the authenticated GitHub CLI to find the
latest [stable distribution](https://github.com/ArtifexSoftware/ghostpdl-downloads/releases/latest)
and fetches the matching `ghostpdl-X.Y.Z` source tag. It rejects release
candidates and downgrades.

The **Update GhostPDL** workflow runs on Mondays or on manual dispatch from
the default branch. It pushes a versioned branch and opens a PR. The
organization and repository must allow GitHub Actions to create pull
requests. If that step is blocked, use the comparison link in the job
summary to open the PR. A maintainer may need to approve the CI run for
a PR created by the workflow token.

Dependabot checks npm, GitHub Actions and Docker weekly. Review and merge
updates separately from publishing a version tag.

## Publishing a release

Update the npm package version and lockfile together. Push a tag matching
`v` plus the exact version in `package.json`. For example, `1.2.0` requires
`v1.2.0` and publishes to `latest`. A version such as `1.2.0-rc.1` requires
`v1.2.0-rc.1` and publishes to `next` as a prerelease.

The workflow checks the tag before building, publishes the tested package
to npm, then creates the GitHub Release with the same artifacts. If only
the GitHub Release fails, use **Re-run failed jobs** while the artifacts
are still available. Re-running every job would try to publish the same
npm version twice.

## License

### ghostpdl-wasm (this WASM package)

This package is licensed under the AGPLv3. See [LICENSE](./LICENSE).

### ghostpdl (original Ghostscript)

GhostPDL/Ghostscript is licensed under the AGPLv3. See the original repository: <https://github.com/ArtifexSoftware/ghostpdl>
