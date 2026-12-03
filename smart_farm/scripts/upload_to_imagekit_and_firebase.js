/**
 * Krushi Mithra - Automated ImageKit & Firebase Uploader and Synchronizer
 * 
 * This script:
 * 1. Reads images from assets/images/crops/ and assets/images/
 * 2. Uploads them to your ImageKit.io account using ImageKit REST API
 * 3. Saves the resulting CDN URLs into Firebase Firestore (collection: 'app_assets')
 * 4. Generates a local fallback file 'assets_cdn_map.json'
 * 
 * Usage:
 *   node scripts/upload_to_imagekit_and_firebase.js
 */

const fs = require('fs');
const path = require('path');

// 1. Load ImageKit Configuration
const configPath = path.join(__dirname, '..', 'imagekit_config.json');
if (!fs.existsSync(configPath)) {
  console.error('\n❌ ERROR: imagekit_config.json not found in root directory!');
  console.log('Please fill in imagekit_config.json with your ImageKit credentials:');
  console.log(JSON.stringify({
    publicKey: "your_public_key",
    privateKey: "your_private_key",
    urlEndpoint: "https://ik.imagekit.io/your_id"
  }, null, 2));
  process.exit(1);
}

const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));

if (
  !config.privateKey ||
  config.privateKey.includes('YOUR_') ||
  !config.urlEndpoint ||
  config.urlEndpoint.includes('YOUR_')
) {
  console.error('\n⚠️  ACTION REQUIRED: Please enter your real ImageKit credentials in imagekit_config.json!');
  console.log('Open imagekit_config.json and set:');
  console.log('- privateKey (starts with "private_...")');
  console.log('- publicKey (starts with "public_...")');
  console.log('- urlEndpoint (e.g. "https://ik.imagekit.io/your_account")');
  console.log('\nYou can find these in your ImageKit Dashboard -> Developer -> API Keys.');
  process.exit(1);
}

// 2. Initialize Firebase Admin
let admin;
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
  } else {
    console.warn('⚠️  serviceAccountKey.json not found in functions/, skipping Firestore sync.');
  }
} catch (e) {
  console.warn('⚠️  Could not load firebase-admin:', e.message);
}

// 3. Helper to Upload a single file to ImageKit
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
    headers: {
      'Authorization': authHeader
    },
    body: formData
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`ImageKit Upload failed for ${fileName} [HTTP ${res.status}]: ${errText}`);
  }

  const data = await res.json();
  return data.url;
}

async function main() {
  console.log('\n🚀 Starting Krushi Mithra ImageKit & Firebase Synchronization...\n');

  const cropsDir = path.join(__dirname, '..', 'assets', 'images', 'crops');
  const generalImagesDir = path.join(__dirname, '..', 'assets', 'images');

  const cropCdnMap = {};
  const generalCdnMap = {};

  // Upload Crop Images
  if (fs.existsSync(cropsDir)) {
    const cropFiles = fs.readdirSync(cropsDir).filter(f => f.endsWith('.jpg') || f.endsWith('.png'));
    console.log(`🌾 Found ${cropFiles.length} crop images to upload to ImageKit...`);

    for (let i = 0; i < cropFiles.length; i++) {
      const file = cropFiles[i];
      const cropKey = path.basename(file, path.extname(file)); // e.g. "tomato"
      const fullPath = path.join(cropsDir, file);

      process.stdout.write(` [${i + 1}/${cropFiles.length}] Uploading ${file}... `);
      try {
        const cdnUrl = await uploadToImageKit(fullPath, '/krushi_mithra/crops', file);
        cropCdnMap[cropKey] = cdnUrl;
        console.log(`✅ ${cdnUrl}`);
      } catch (err) {
        console.log(`❌ Error: ${err.message}`);
      }
    }
  }

  // Upload General App Assets (seeds, fertilizers, logo, banners)
  if (fs.existsSync(generalImagesDir)) {
    const generalFiles = fs.readdirSync(generalImagesDir).filter(f => {
      const ext = path.extname(f).toLowerCase();
      return (ext === '.jpg' || ext === '.png' || ext === '.webp') && !fs.statSync(path.join(generalImagesDir, f)).isDirectory();
    });

    console.log(`\n📦 Found ${generalFiles.length} general app assets to upload...`);

    for (let i = 0; i < generalFiles.length; i++) {
      const file = generalFiles[i];
      const assetKey = path.basename(file, path.extname(file));
      const fullPath = path.join(generalImagesDir, file);

      process.stdout.write(` [${i + 1}/${generalFiles.length}] Uploading ${file}... `);
      try {
        const cdnUrl = await uploadToImageKit(fullPath, '/krushi_mithra/app_assets', file);
        generalCdnMap[assetKey] = cdnUrl;
        console.log(`✅ ${cdnUrl}`);
      } catch (err) {
        console.log(`❌ Error: ${err.message}`);
      }
    }
  }

  // Save local mapping file
  const localMapPath = path.join(__dirname, '..', 'assets_cdn_map.json');
  const fullMap = {
    updatedAt: new Date().toISOString(),
    imageKitEndpoint: config.urlEndpoint,
    crops: cropCdnMap,
    general: generalCdnMap
  };
  fs.writeFileSync(localMapPath, JSON.stringify(fullMap, null, 2), 'utf8');
  console.log(`\n💾 Saved local CDN map to: assets_cdn_map.json`);

  // Write to Firebase Firestore
  if (db) {
    console.log('\n🔥 Syncing CDN URLs to Firebase Firestore...');
    try {
      await db.collection('app_assets').doc('crop_images').set({
        ...cropCdnMap,
        _updatedAt: admin.firestore.FieldValue.serverTimestamp()
      }, { merge: true });
      console.log('✅ Updated Firestore: app_assets/crop_images');

      await db.collection('app_assets').doc('general_images').set({
        ...generalCdnMap,
        _updatedAt: admin.firestore.FieldValue.serverTimestamp()
      }, { merge: true });
      console.log('✅ Updated Firestore: app_assets/general_images');

      console.log('🎉 All CDN URLs successfully published to Firebase Firestore!');
    } catch (e) {
      console.error('❌ Failed to write to Firestore:', e.message);
    }
  }

  console.log('\n✨ COMPLETE! All images are now in ImageKit and synced with Firebase.\n');
}

main().catch(err => {
  console.error('\n❌ Fatal Error:', err);
  process.exit(1);
});
