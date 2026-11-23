const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const path = require('path');
const [, , srcKey, dstKey] = process.argv;

const init = (key, name) =>
  getFirestore(
    initializeApp({ credential: cert(require(path.resolve(key))) }, name)
  );

const src = init(srcKey, 'src');
const dst = init(dstKey, 'dst');

// users are skipped on purpose
const SKIP = ['users'];

async function copyCol(srcCol, dstCol) {
  const snap = await srcCol.get();
  for (const doc of snap.docs) {
    await dstCol.doc(doc.id).set(doc.data());
    for (const sub of await doc.ref.listCollections()) {
      await copyCol(sub, dstCol.doc(doc.id).collection(sub.id));
    }
  }
}

(async () => {
  for (const col of await src.listCollections()) {
    if (SKIP.includes(col.id)) { console.log('skipped', col.id); continue; }
    await copyCol(col, dst.collection(col.id));
    console.log('copied', col.id);
  }
})();
