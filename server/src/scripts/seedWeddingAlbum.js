require('dotenv').config({ quiet: true });

const mongoose = require('mongoose');
const { connectDatabase } = require('../config/database');
const WeddingInvitation = require('../models/WeddingInvitation');

async function seedWeddingAlbum() {
  await connectDatabase();
  const slug = 'quoc-viet-huong-giang';
  await WeddingInvitation.findOneAndUpdate(
    { slug },
    {
      $setOnInsert: {
        title: 'Thiệp cưới Quốc Việt & Hương Giang',
        couple: {
          groom: { name: 'Quốc Việt' },
          bride: { name: 'Hương Giang' },
        },
      },
    },
    { upsert: true, runValidators: true, timestamps: false },
  );
  console.log(`Đã chuẩn bị album: ${slug}`);
}

seedWeddingAlbum()
  .catch((error) => {
    console.error('Không thể chuẩn bị album:', error.message);
    process.exitCode = 1;
  })
  .finally(() => mongoose.disconnect());
