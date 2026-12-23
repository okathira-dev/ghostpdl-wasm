import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { PNG } from "pngjs";
import loadGhostscript from "@okathira/ghostpdl-wasm";
import loadDirect from "@okathira/ghostpdl-wasm/gs.js";

test("the package loads the pinned Ghostscript version", async () => {
  assert.equal(loadGhostscript, loadDirect);
  const expected = await readFile(new URL("../ghostpdl.version", import.meta.url), "utf8");
  const lines = [];
  const gs = await loadGhostscript({ print: (line) => lines.push(line) });
  assert.equal(gs.callMain(["--version"]), 0);
  assert.equal(lines.join("\n").trim(), expected.trim());
});

async function convert(input, data, device, output) {
  const gs = await loadGhostscript();
  gs.FS.writeFile(input, data);
  const status = gs.callMain([
    "-q", "-dBATCH", "-dNOPAUSE", "-r72",
    `-sDEVICE=${device}`, `-sOutputFile=${output}`, input,
  ]);
  assert.equal(status, 0);
  return Buffer.from(gs.FS.readFile(output));
}

test("converts PostScript to PDF and renders the page at 72 dpi", async () => {
  const ps = `%!PS
<< /PageSize [48 36] >> setpagedevice
5 5 20 10 rectfill
showpage
`;
  const pdf = await convert("input.ps", ps, "pdfwrite", "page.pdf");
  assert.equal(pdf.toString("ascii", 0, 5), "%PDF-");

  const rewritten = await convert("page.pdf", pdf, "pdfwrite", "copy.pdf");
  const png = await convert("copy.pdf", rewritten, "png16m", "page.png");
  const { width, height, data } = PNG.sync.read(png);
  assert.equal(width, 48);
  assert.equal(height, 36);

  // PostScript's origin is at the bottom left, PNG's at the top left.
  function pixel(x, y) {
    const offset = 4 * (y * width + x);
    return [...data.subarray(offset, offset + 4)];
  }
  assert.deepEqual(pixel(10, 26), [0, 0, 0, 255]);
  assert.deepEqual(pixel(10, 10), [255, 255, 255, 255]);
});
