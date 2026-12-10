FROM ghost:6.82.0-alpine

# Install the S3 Storage Adapter (used for Cloudflare R2)
RUN npm install ghost-storage-adapter-s3@2.8.0

RUN mkdir -p $GHOST_INSTALL/current/core/server/adapters/storage/s3 && \
    cp -r ./node_modules/ghost-storage-adapter-s3/* $GHOST_INSTALL/current/core/server/adapters/storage/s3

# Newer Ghost exports its storage base class by name; the adapter expects it as
# the default export, so Ghost crashes on startup
RUN sed -i 's/class Store extends _ghostStorageBase2.default/class Store extends _ghostStorageBase.StorageBase/' \
      $GHOST_INSTALL/current/core/server/adapters/storage/s3/index.js

# Fail the build, rather than the blog, if Ghost can't use the adapter
RUN cd $GHOST_INSTALL/current && node -e ' \
  const { StorageBase } = require("ghost-storage-base"); \
  const Adapter = require("./core/server/adapters/storage/s3"); \
  const store = new (Adapter.default || Adapter)({ bucket: "test", region: "auto", assetHost: "https://example.com" }); \
  if (!(store instanceof StorageBase)) throw new Error("S3 adapter does not extend the Ghost storage base"); \
  for (const m of store.requiredFns || []) if (typeof store[m] !== "function") throw new Error("S3 adapter lacks " + m); \
  console.log("S3 adapter OK:", (store.requiredFns || []).join(" "))'

# Cleanup
RUN npm cache clean --force
