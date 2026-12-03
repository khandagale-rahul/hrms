import type { RouteObject } from "react-router";
import App from "./App";
import { NotFoundPage } from "./components/NotFoundPage";

// Shared by the browser router (main.tsx) and the memory router in tests,
// so tests exercise the real route table.
export const routes: RouteObject[] = [
  {
    path: "/",
    element: <App />,
    children: [{ path: "*", element: <NotFoundPage /> }],
  },
];
