import assert from "node:assert/strict";
import test from "node:test";
import { isPrerelease } from "../scripts/release-tag.mjs";

test("the release channel follows the matching package version", () => {
  assert.equal(isPrerelease("v1.2.0", "1.2.0"), false);
  assert.equal(isPrerelease("v1.2.0-0", "1.2.0-0"), true);
  assert.equal(isPrerelease("v1.2.0-rc.1", "1.2.0-rc.1"), true);
});

test("a mismatched release tag stops publication", () => {
  for (const tag of ["v1.1.0", "v1.2.0-rc.1", "1.2.0", undefined]) {
    assert.throws(() => isPrerelease(tag, "1.2.0"), /Expected tag v1\.2\.0/);
  }
});
