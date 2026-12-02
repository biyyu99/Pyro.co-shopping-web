import jwt, { SignOptions } from 'jsonwebtoken';
import { env } from '../config/env';

export function signToken(
  id: number | string,
  role: 'admin' | 'pembeli' = 'pembeli',
  email?: string,
  nama?: string
): string {
  return jwt.sign({ id, role, email, nama }, env.JWT_SECRET, {
    expiresIn: env.JWT_EXPIRES_IN as SignOptions['expiresIn'],
  });
}
