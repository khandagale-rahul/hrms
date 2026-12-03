import { setupServer } from "msw/node";

// No default handlers: each test declares the API responses it relies on
// with server.use(...), so a test reads as a complete story.
export const server = setupServer();
