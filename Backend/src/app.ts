import cors from 'cors';
import express from 'express';
import helmet from 'helmet';
import { errorHandler, notFound } from './middleware/errorHandler';
import routes from './routes';

const app = express();

app.use(
  helmet({
    crossOriginResourcePolicy: false,
  })
);

// Izinkan CORS dari semua origin (Flutter Web, Android Emulator, localhost berbagai port, mobile apps)
app.use(
  cors({
    origin: true,
    credentials: true,
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization', 'Accept'],
  })
);

app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// Root route
app.get('/', (_req, res) => {
  res.json({
    message: 'Pyro.co Backend API running',
    status: 'Server aktif dan berjalan',
    docs: 'Akses /api untuk melihat daftar endpoint lengkap',
  });
});

// Mount semua API routes di /api
app.use('/api', routes);

app.use(notFound);
app.use(errorHandler);

export default app;
