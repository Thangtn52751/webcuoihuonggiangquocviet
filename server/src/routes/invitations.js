const express = require('express');
const WeddingInvitation = require('../models/WeddingInvitation');
const RSVP = require('../models/RSVP');
const GuestbookEntry = require('../models/GuestbookEntry');
const AlbumPhotoLike = require('../models/AlbumPhotoLike');
const { requireAdmin } = require('../middleware/adminAuth');
const { sendRsvpNotification } = require('../services/mailer');
const { buildGoogleMapsLinks } = require('../services/googleMaps');

const router = express.Router();

function cleanText(value) {
  return typeof value === 'string' ? value.replace(/<[^>]*>/g, '').trim() : value;
}

async function findInvitation(slug) {
  return WeddingInvitation.findOne({ slug: slug.toLowerCase() });
}

function hasPlaceDetails(place) {
  return Boolean(
    place && (
      place.name
      || place.address
      || (Number.isFinite(place.latitude) && Number.isFinite(place.longitude))
      || place.placeId
    ),
  );
}

router.get('/:slug/map/families', async (req, res) => {
  const invitation = await findInvitation(req.params.slug);
  if (!invitation) {
    return res.status(404).json({ message: 'Không tìm thấy thiệp cưới.' });
  }

  const familiesBySide = new Map(
    invitation.families.map((family) => [family.side, family]),
  );
  const locations = ['groom', 'bride'].flatMap((side) => {
    const family = familiesBySide.get(side);
    if (!family || !hasPlaceDetails(family)) return [];

    const title = side === 'groom' ? 'Địa chỉ nhà trai' : 'Địa chỉ nhà gái';
    const place = {
      name: title,
      address: family.address,
      placeId: family.placeId,
      latitude: family.latitude,
      longitude: family.longitude,
    };

    return [{
      side,
      title,
      address: family.address,
      placeId: family.placeId,
      latitude: family.latitude,
      longitude: family.longitude,
      maps: buildGoogleMapsLinks(place),
    }];
  });

  return res.json({ data: { locations } });
});

router.get('/:slug/map', async (req, res) => {
  const invitation = await findInvitation(req.params.slug);
  if (!invitation) {
    return res.status(404).json({ message: 'Không tìm thấy thiệp cưới.' });
  }

  const requestedEvent = req.query.event;
  if (
    requestedEvent !== undefined
    && (typeof requestedEvent !== 'string'
      || !['ceremony', 'reception'].includes(requestedEvent))
  ) {
    return res.status(400).json({
      message: 'event chỉ nhận ceremony hoặc reception.',
    });
  }

  let event = requestedEvent || 'reception';
  let place = invitation[event]?.place;
  if (!requestedEvent && !hasPlaceDetails(place)) {
    event = 'ceremony';
    place = invitation.ceremony?.place;
  }

  if (!hasPlaceDetails(place)) {
    return res.status(404).json({
      message: 'Thiệp chưa có địa điểm cho sự kiện này.',
    });
  }

  const maps = buildGoogleMapsLinks(place);
  if (!maps) {
    return res.status(404).json({
      message: 'Chưa đủ thông tin để tạo bản đồ cho địa điểm này.',
    });
  }

  return res.json({
    data: {
      event,
      title: 'Bản đồ tương tác',
      venue: {
        name: place.name,
        address: place.address,
        placeId: place.placeId,
        latitude: place.latitude,
        longitude: place.longitude,
      },
      maps,
    },
  });
});

function isAlbumVisitorId(value) {
  return typeof value === 'string' && /^[a-f0-9]{32}$/.test(value);
}

router.get('/:slug/album/likes', async (req, res) => {
  const { visitorId } = req.query;
  if (!isAlbumVisitorId(visitorId)) {
    return res.status(400).json({ message: 'Mã khách xem album không hợp lệ.' });
  }

  const invitation = await findInvitation(req.params.slug);
  if (!invitation) return res.status(404).json({ message: 'Không tìm thấy thiệp cưới.' });

  const photos = await AlbumPhotoLike.aggregate([
    { $match: { invitation: invitation._id } },
    { $group: {
      _id: '$photoId',
      count: { $sum: 1 },
      liked: { $max: { $eq: ['$visitorId', visitorId] } },
    } },
    { $sort: { count: -1, _id: 1 } },
    { $project: { _id: 0, photoId: '$_id', count: 1, liked: 1 } },
  ]);

  res.set('Cache-Control', 'no-store');
  return res.json({ data: photos });
});

router.patch('/:slug/album/likes/:photoId', async (req, res) => {
  const { photoId } = req.params;
  const { visitorId, liked } = req.body;
  if (!/^[a-z0-9_][a-z0-9_-]{0,63}$/.test(photoId)
      || !isAlbumVisitorId(visitorId)
      || typeof liked !== 'boolean') {
    return res.status(400).json({ message: 'Thông tin lượt yêu thích không hợp lệ.' });
  }

  const invitation = await findInvitation(req.params.slug);
  if (!invitation) return res.status(404).json({ message: 'Không tìm thấy thiệp cưới.' });

  await AlbumPhotoLike.init();
  const photo = { invitation: invitation._id, photoId };
  const like = { ...photo, visitorId };
  if (liked) {
    try {
      await AlbumPhotoLike.updateOne(like, { $setOnInsert: like }, { upsert: true });
    } catch (error) {
      if (error.code !== 11000) throw error;
    }
  } else {
    await AlbumPhotoLike.deleteOne(like);
  }

  const count = await AlbumPhotoLike.countDocuments(photo);
  res.set('Cache-Control', 'no-store');
  return res.json({ data: { photoId, count, liked } });
});

router.get('/:slug', async (req, res) => {
  const invitation = await findInvitation(req.params.slug);
  if (!invitation) return res.status(404).json({ message: 'Không tìm thấy thiệp cưới.' });
  return res.json({ data: invitation });
});

router.post('/:slug/rsvps', async (req, res) => {
  const invitation = await findInvitation(req.params.slug);
  if (!invitation) return res.status(404).json({ message: 'Không tìm thấy thiệp cưới.' });

  const { guestName, attendance, guestCount, phone, note } = req.body;
  if (!['attending', 'not-attending'].includes(attendance)) {
    return res.status(400).json({ message: 'attendance phải là attending hoặc not-attending.' });
  }

  const guests = attendance === 'attending' ? (guestCount ?? 1) : 0;
  if (!Number.isInteger(guests) || guests < 0 || guests > 20) {
    return res.status(400).json({ message: 'guestCount phải là số nguyên từ 0 đến 20.' });
  }

  const rsvp = await RSVP.create({
    invitation: invitation._id,
    guestName: cleanText(guestName),
    attendance,
    guestCount: guests,
    phone: cleanText(phone ?? ''),
    note: cleanText(note ?? ''),
  });

  let notificationSent = true;
  try {
    await sendRsvpNotification({ invitation, rsvp });
  } catch (error) {
    notificationSent = false;
    console.error('Không gửi được email thông báo RSVP:', error.message);
  }

  return res.status(201).json({
    message: notificationSent
      ? 'Đã ghi nhận xác nhận tham dự và gửi email thông báo.'
      : 'Đã lưu xác nhận tham dự nhưng email chưa gửi được; hãy kiểm tra cấu hình SMTP.',
    notificationSent,
    data: rsvp,
  });
});

router.get('/:slug/guestbook', async (req, res) => {
  const invitation = await findInvitation(req.params.slug);
  if (!invitation) return res.status(404).json({ message: 'Không tìm thấy thiệp cưới.' });

  const requestedPage = Number.parseInt(req.query.page, 10) || 1;
  const requestedLimit = Number.parseInt(req.query.limit, 10) || 20;
  const page = Math.max(1, requestedPage);
  const limit = Math.min(50, Math.max(1, requestedLimit));
  const filter = { invitation: invitation._id };
  const [entries, total] = await Promise.all([
    GuestbookEntry.find(filter).sort({ createdAt: -1 }).skip((page - 1) * limit).limit(limit).lean(),
    GuestbookEntry.countDocuments(filter),
  ]);

  return res.json({ data: entries, pagination: { page, limit, total } });
});

router.post('/:slug/guestbook', async (req, res) => {
  const invitation = await findInvitation(req.params.slug);
  if (!invitation) return res.status(404).json({ message: 'Không tìm thấy thiệp cưới.' });

  const entry = await GuestbookEntry.create({
    invitation: invitation._id,
    name: cleanText(req.body.name),
    message: cleanText(req.body.message),
  });
  return res.status(201).json({
    message: 'Đã gửi lời chúc.',
    data: entry,
  });
});

router.post('/', requireAdmin, async (req, res) => {
  const invitation = await WeddingInvitation.create(req.body);
  return res.status(201).json({ data: invitation });
});

router.patch('/:slug', requireAdmin, async (req, res) => {
  const invitation = await WeddingInvitation.findOneAndUpdate(
    { slug: req.params.slug.toLowerCase() },
    req.body,
    { new: true, runValidators: true, strict: 'throw' },
  );
  if (!invitation) return res.status(404).json({ message: 'Không tìm thấy thiệp cưới.' });
  return res.json({ data: invitation });
});

router.get('/:slug/rsvps', requireAdmin, async (req, res) => {
  const invitation = await findInvitation(req.params.slug);
  if (!invitation) return res.status(404).json({ message: 'Không tìm thấy thiệp cưới.' });
  const data = await RSVP.find({ invitation: invitation._id }).sort({ createdAt: -1 }).lean();
  return res.json({ data });
});

module.exports = router;
