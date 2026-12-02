export interface UserJwtPayload {
  id: number;
  role: 'admin' | 'buyer';
  email?: string;
  nama?: string;
}

declare global {
  namespace Express {
    interface Request {
      user?: UserJwtPayload;
    }
  }
}
