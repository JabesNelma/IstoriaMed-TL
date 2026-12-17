const { execSync } = require('child_process');
const path = require('path');

module.exports = async () => {
  const databaseUrl =
    process.env.TEST_DATABASE_URL ||
    'postgresql://istoriamed:istoriamed@localhost:54323/istoriamed_test?schema=public';
  const root = path.resolve(__dirname, '..');
  execSync('npx prisma db push --skip-generate --accept-data-loss', {
    cwd: root,
    env: { ...process.env, DATABASE_URL: databaseUrl },
    stdio: 'inherit',
  });
};
