import { Router } from 'express';
import { getProfile, login, logout, register, updateProfile } from '../controllers/auth.controller';
import { requireAuth } from '../middleware/auth';

const router = Router();

router.post('/register', register);
router.post('/login', login);
router.post('/logout', logout);
router.get('/me', requireAuth, getProfile);
router.put('/me', requireAuth, updateProfile);

export default router;
