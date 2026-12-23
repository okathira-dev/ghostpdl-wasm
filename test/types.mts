import load, { type GhostscriptModule } from "@okathira/ghostpdl-wasm";
import direct from "@okathira/ghostpdl-wasm/gs.js";

const gs: GhostscriptModule = await load({ print: console.log });
const code: number = gs.callMain(["--version"]);
const data: Uint8Array = gs.FS.readFile("output.pdf", { encoding: "binary" });
const factory: typeof load = direct;
