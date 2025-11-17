# Multi-stage Dockerfile with Security Best Practices
# This is a sample Dockerfile - adapt it to your application needs

# Stage 1: Build Stage
FROM node:18-alpine AS builder

# Security: Run as non-root user
RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S appuser -G appgroup

# Set working directory
WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies with clean install
RUN npm ci --only=production && \
    npm cache clean --force

# Copy application code
COPY --chown=appuser:appgroup . .

# Build application (if needed)
# RUN npm run build

# Stage 2: Runtime Stage
FROM node:18-alpine AS runtime

# Metadata labels
LABEL maintainer="security@example.com" \
      org.opencontainers.image.title="DevSecOps Sample App" \
      org.opencontainers.image.description="Secure containerized application" \
      org.opencontainers.image.version="1.0.0" \
      org.opencontainers.image.vendor="Example Corp" \
      org.opencontainers.image.licenses="MIT"

# Security: Install security updates
RUN apk --no-cache upgrade && \
    apk --no-cache add \
    dumb-init \
    ca-certificates && \
    rm -rf /var/cache/apk/*

# Security: Create non-root user
RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S appuser -G appgroup

# Set working directory
WORKDIR /app

# Security: Copy files with proper ownership
COPY --from=builder --chown=appuser:appgroup /app/node_modules ./node_modules
COPY --from=builder --chown=appuser:appgroup /app/package*.json ./
COPY --chown=appuser:appgroup . .

# Security: Remove unnecessary files
RUN rm -rf \
    .git \
    .github \
    .vscode \
    .gitignore \
    .dockerignore \
    README.md \
    Dockerfile* \
    tests \
    *.test.js \
    *.spec.js

# Security: Set proper file permissions
RUN chmod -R 555 /app && \
    chmod -R 755 /app/node_modules

# Security: Switch to non-root user
USER appuser

# Security: Drop all capabilities and add only required ones
# Uncomment if using in Kubernetes with security context

# Security: Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
  CMD node -e "require('http').get('http://localhost:3000/health', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})"

# Expose port (documentation only)
EXPOSE 3000

# Security: Use dumb-init to handle signals properly
ENTRYPOINT ["/usr/bin/dumb-init", "--"]

# Start application
CMD ["node", "index.js"]
