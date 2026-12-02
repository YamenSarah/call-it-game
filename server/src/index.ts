import { listen } from '@colyseus/tools';
import app from './app.config.js';

const port = Number.parseInt(process.env.PORT ?? '8080', 10);
await listen(app, port);
