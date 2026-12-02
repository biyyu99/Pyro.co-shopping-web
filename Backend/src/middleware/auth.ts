import { RequestHandler } from 'express';
import jwt, { JwtPayload } from 'jsonwebtoken';
import { env } from '../config/env';
import { AppError } from '../utils/AppError';
import { UserJwtPayload } from '../types/express';

/**
 * Middleware untuk memastikan user sudah login dengan Bearer JWT
 */
export const requireAuth: RequestHandler = (req, _res, next) => {
  const header = req.headers.authorization;

  if (!header || !header.startsWith('Bearer ')) {
    return next(new AppError(401, 'Token tidak ditemukan. Silakan login terlebih dahulu'));
  }

  try {
    const payload = jwt.verify(header.slice(7), env.JWT_SECRET) as JwtPayload & UserJwtPayload;
    const rawRole = payload.role?.toLowerCase();
    req.user = {
      id: Number(payload.id),
      role: rawRole === 'admin' ? 'admin' : 'buyer',
      email: payload.email,
      nama: payload.nama,
    };
    next();
  } catch {
    next(new AppError(401, 'Token tidak valid atau sudah kedaluwarsa'));
  }
};

/**
 * Middleware untuk memeriksa role user (misal: 'admin' saja)
 */
export const requireRole = (allowedRole: 'admin' | 'buyer'): RequestHandler => {
  return (req, _res, next) => {
    if (!req.user) {
      return next(new AppError(401, 'Silakan login terlebih dahulu'));
    }

    if (req.user.role !== allowedRole) {
      return next(new AppError(403, `Akses ditolak: Hanya pengguna dengan role ${allowedRole} yang diizinkan`));
    }

    next();
  };
};
