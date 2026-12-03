import { ErrorRequestHandler, RequestHandler } from 'express';
import multer from 'multer';
import { ZodError } from 'zod';
import { AppError } from '../utils/AppError';

export const notFound: RequestHandler = (req, _res, next) => {
  next(new AppError(404, `Route ${req.method} ${req.originalUrl} tidak ditemukan`));
};

export const errorHandler: ErrorRequestHandler = (err, _req, res, _next) => {
  if (err instanceof ZodError) {
    return res.status(400).json({
      message: 'Validasi input gagal',
      errors: err.issues.map((issue) => ({
        field: issue.path.join('.'),
        message: issue.message,
      })),
    });
  }

  if (err instanceof multer.MulterError) {
    const message =
      err.code === 'LIMIT_FILE_SIZE'
        ? 'Ukuran gambar maksimal 5 MB'
        : `Upload gagal: ${err.message}`;
    return res.status(400).json({ message });
  }

  if (err instanceof AppError) {
    return res.status(err.statusCode).json({ message: err.message });
  }

  // Error PostgreSQL: unique constraint violation (kode 23505)
  if (err && typeof err === 'object' && 'code' in err && err.code === '23505') {
    return res.status(409).json({ message: 'Data sudah ada (duplikat)' });
  }

  console.error(err);
  const detail = err instanceof Error ? err.message : String(err);
  const code =
    err && typeof err === 'object' && 'code' in err ? String(err.code) : undefined;
  res.status(500).json({
    message: 'Terjadi kesalahan pada server',
    detail,
    ...(code ? { code } : {}),
  });
};
