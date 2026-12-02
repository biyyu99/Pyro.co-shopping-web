import path from 'path';
import multer from 'multer';
import { AppError } from '../utils/AppError';

const storage = multer.memoryStorage();

const fileFilter = (
  _req: any,
  file: Express.Multer.File,
  cb: multer.FileFilterCallback,
) => {
  const allowedMimes = ['image/jpeg', 'image/png', 'image/webp', 'image/jpg'];
  const allowedExts = ['.jpg', '.jpeg', '.png', '.webp'];
  const ext = path.extname(file.originalname || '').toLowerCase();

  if (
    allowedMimes.includes(file.mimetype.toLowerCase()) ||
    (file.mimetype === 'application/octet-stream' && allowedExts.includes(ext)) ||
    allowedExts.includes(ext)
  ) {
    cb(null, true);
  } else {
    cb(new AppError(400, 'Format file harus berupa gambar (JPEG, PNG, WEBP)'));
  }
};

export const upload = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: 5 * 1024 * 1024, // 5 MB
  },
});
