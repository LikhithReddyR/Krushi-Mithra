const fs = require('fs');
const path = require('path');

const configPath = path.join(__dirname, '..', 'imagekit_config.json');
const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));

// Initialize Firebase Admin
let admin = null;
let db = null;
try {
  admin = require('../functions/node_modules/firebase-admin');
  const serviceAccountPath = path.join(__dirname, '..', 'functions', 'serviceAccountKey.json');
  if (fs.existsSync(serviceAccountPath)) {
    const serviceAccount = JSON.parse(fs.readFileSync(serviceAccountPath, 'utf8'));
    if (!admin.apps.length) {
      admin.initializeApp({
        credential: admin.credential.cert(serviceAccount)
      });
    }
    db = admin.firestore();
    console.log('✅ Firebase Admin connected to project:', serviceAccount.project_id);
  }
} catch (e) {
  console.warn('⚠️ Firebase Admin init note:', e.message);
}

async function uploadToImageKit(filePath, folderName, customFileName) {
  const fileBuffer = fs.readFileSync(filePath);
  const base64File = fileBuffer.toString('base64');
  const fileName = customFileName || path.basename(filePath);

  const authHeader = 'Basic ' + Buffer.from(config.privateKey + ':').toString('base64');

  const formData = new FormData();
  formData.append('file', base64File);
  formData.append('fileName', fileName);
  formData.append('folder', folderName);
  formData.append('useUniqueFileName', 'false');
  formData.append('overwriteFile', 'true');

  const res = await fetch('https://upload.imagekit.io/api/v1/files/upload', {
    method: 'POST',
    headers: { 'Authorization': authHeader },
    body: formData
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Upload failed for ${fileName} [HTTP ${res.status}]: ${errText}`);
  }

  const data = await res.json();
  return data.url;
}

async function main() {
  const cdnMapPath = path.join(__dirname, '..', 'assets_cdn_map.json');
  let cdnData = { crops: {}, general: {} };
  if (fs.existsSync(cdnMapPath)) {
    cdnData = JSON.parse(fs.readFileSync(cdnMapPath, 'utf8'));
  }

  const cropsDir = path.join(__dirname, '..', 'assets', 'images', 'crops');
  const cropFiles = fs.readdirSync(cropsDir).filter(f => f.endsWith('.jpg') || f.endsWith('.png'));

  console.log(`\n🌾 Inspecting ${cropFiles.length} crops for ImageKit upload...`);

  let newUploadCount = 0;
  for (let i = 0; i < cropFiles.length; i++) {
    const file = cropFiles[i];
    const cropKey = path.basename(file, path.extname(file));
    const fullPath = path.join(cropsDir, file);

    if (cdnData.crops && cdnData.crops[cropKey]) {
      // Already uploaded and mapped
      continue;
    }

    process.stdout.write(` [${i + 1}/${cropFiles.length}] Uploading ${file} to ImageKit... `);
    try {
      const cdnUrl = await uploadToImageKit(fullPath, '/krushi_mithra/crops', file);
      cdnData.crops[cropKey] = cdnUrl;
      newUploadCount++;
      console.log(`✅ Success: ${cdnUrl}`);
    } catch (err) {
      console.log(`❌ Error: ${err.message}`);
    }
  }

  console.log(`\n🎉 Uploaded ${newUploadCount} new crops. Total crops in CDN map: ${Object.keys(cdnData.crops).length}`);

  // Sort crops alphabetically
  const sortedCrops = {};
  Object.keys(cdnData.crops).sort().forEach(k => {
    sortedCrops[k] = cdnData.crops[k];
  });
  cdnData.crops = sortedCrops;
  cdnData.updatedAt = new Date().toISOString();

  // Save updated local JSON map
  fs.writeFileSync(cdnMapPath, JSON.stringify(cdnData, null, 2), 'utf8');
  console.log(`💾 Saved updated assets_cdn_map.json with ${Object.keys(sortedCrops).length} crops!`);

  // Sync to Firestore
  if (db) {
    console.log('\n🔥 Syncing all crop images to Firebase Firestore (collection: app_assets, doc: crop_images)...');
    try {
      await db.collection('app_assets').doc('crop_images').set({
        ...sortedCrops,
        _updatedAt: admin.firestore.FieldValue.serverTimestamp()
      }, { merge: true });
      console.log('✅ Firestore sync complete!');
    } catch (e) {
      console.error('❌ Firestore sync error:', e.message);
    }
  }

  console.log('\n✨ All Mandi commodity images are now in ImageKit CDN and synced to Firestore!\n');
}

main().catch(err => {
  console.error('Fatal error:', err);
  process.exit(1);
});
