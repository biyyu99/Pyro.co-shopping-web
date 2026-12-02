import { Router } from 'express';
import { getAdminDashboard, getBuyerDashboard } from '../controllers/dashboard.controller';
import { requireAuth, requireRole } from '../middleware/auth';

const router = Router();

router.use(requireAuth);

// Dashboard khusus Admin
router.get('/admin', requireRole('admin'), getAdminDashboard);

// Dashboard khusus Pembeli
router.get('/pembeli', getBuyerDashboard);

export default router;
