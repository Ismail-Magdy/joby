import assert from "node:assert/strict";
import test from "node:test";

import { apkDownloadUrl } from "./apk-link.ts";

const id = "1AbCdEfGhIjKlMnOpQrStUvWxYz012345";

test("a Drive share link becomes a direct download address", () => {
  const direct = `https://drive.google.com/uc?export=download&id=${id}`;
  assert.equal(apkDownloadUrl(`https://drive.google.com/file/d/${id}/view?usp=sharing`), direct);
  assert.equal(apkDownloadUrl(`https://drive.google.com/open?id=${id}`), direct);
  assert.equal(apkDownloadUrl(direct), direct);
});

test("anything that is not a Drive file link is refused", () => {
  assert.equal(apkDownloadUrl(null), null);
  assert.equal(apkDownloadUrl(""), null);
  assert.equal(apkDownloadUrl(`http://drive.google.com/file/d/${id}/view`), null);
  assert.equal(apkDownloadUrl(`https://evil.example/file/d/${id}/view`), null);
  assert.equal(apkDownloadUrl("https://drive.google.com/drive/folders/abc"), null);
  assert.equal(apkDownloadUrl("javascript:alert(1)"), null);
});
