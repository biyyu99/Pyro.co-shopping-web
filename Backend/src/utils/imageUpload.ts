import cloudinary from '../config/cloudinary';
import { env } from '../config/env';
import { AppError } from './AppError';

export interface UploadedImage {
  url: string;
  publicId: string;
}

export function isCloudinaryConfigured(): boolean {
  return Boolean(
    env.CLOUDINARY_CLOUD_NAME &&
    env.CLOUDINARY_API_KEY &&
    env.CLOUDINARY_API_SECRET
  );
}

export function uploadImage(buffer: Buffer): Promise<UploadedImage> {
  // Jika kredensial Cloudinary belum diisi di file .env, gunakan default gambar agar testing tidak gagal
  if (!isCloudinaryConfigured()) {
    console.warn('⚠️ Kredensial Cloudinary belum diisi di .env. Menggunakan gambar placeholder default.');
    return Promise.resolve({
      url: 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=800',
      publicId: 'placeholder_sample_id',
    });
  }

  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      {
        folder: 'pyro-shop',
        resource_type: 'image',
        transformation: [{ width: 1200, crop: 'limit' }],
      },
      (error, result) => {
        if (error || !result) {
          return reject(error ?? new AppError(500, 'Upload gambar ke Cloudinary gagal'));
        }
        resolve({ url: result.secure_url, publicId: result.public_id });
      },
    );
    stream.end(buffer);
  });
}

export async function deleteImage(publicId: string | null | undefined): Promise<void> {
  if (!publicId || publicId === 'placeholder_sample_id' || !isCloudinaryConfigured()) return;
  try {
    await cloudinary.uploader.destroy(publicId);
  } catch (err) {
    // Gagal hapus gambar lama tidak boleh menggagalkan request utama
    console.error('Gagal menghapus gambar di Cloudinary:', err);
  }
}
