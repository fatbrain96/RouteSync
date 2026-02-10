// Configuration for WebSocket server
const config = {
  // Local development
  development: {
    host: 'localhost',
    port: 8080,
    wsUrl: 'ws://localhost:8080'
  },
  
  // Production (update these with your deployed server URLs)
  production: {
    host: '0.0.0.0',
    port: process.env.PORT || 8080,
    wsUrl: process.env.WS_URL || 'ws://localhost:8080'
  }
};

const env = process.env.NODE_ENV || 'development';
module.exports = config[env];

// For easy copy-paste in Flutter apps:
console.log('\n📋 Copy these URLs to your Flutter apps:');
console.log(`Development: ws://localhost:8080`);
console.log(`Production: ${config.production.wsUrl}`);
console.log('\n🚀 Deploy to Railway: https://railway.app/');
console.log('🚀 Deploy to Render: https://render.com/');
console.log('');