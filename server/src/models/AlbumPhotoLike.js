const mongoose = require('mongoose');

const schema = new mongoose.Schema({
  invitation: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'WeddingInvitation',
    required: true,
  },
  photoId: { type: String, required: true },
  visitorId: { type: String, required: true },
});

schema.index({ invitation: 1, photoId: 1, visitorId: 1 }, { unique: true });

module.exports = mongoose.model('AlbumPhotoLike', schema);
