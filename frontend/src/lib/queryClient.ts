import { QueryClient } from "@tanstack/react-query";

// Data changes only through this app's own edits, which invalidate the
// affected queries, so refetching on every window focus adds no value.
export function createQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        staleTime: 30_000,
        retry: 1,
        refetchOnWindowFocus: false,
      },
    },
  });
}
