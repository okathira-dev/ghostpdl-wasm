import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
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

  const png = await convert("page.pdf", pdf, "png16m", "page.png");
  assert.equal(png.toString("hex", 0, 8), "89504e470d0a1a0a");
  assert.equal(png.readUInt32BE(16), 48);
  assert.equal(png.readUInt32BE(20), 36);
});
