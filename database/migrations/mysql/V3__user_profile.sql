ALTER TABLE users
  ADD COLUMN profile_image LONGBLOB NULL,
  ADD COLUMN profile_image_mime VARCHAR(80) NULL;
