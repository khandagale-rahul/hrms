import { http, HttpResponse } from "msw";
import { describe, expect, it } from "vitest";
import { server } from "../test/server";
import { ApiError, apiFetch } from "./client";

describe("apiFetch", () => {
  it("requests the path under /api and returns the parsed JSON", async () => {
    server.use(
      http.get("/api/countries", () =>
        HttpResponse.json([{ code: "IN", name: "India" }]),
      ),
    );

    await expect(apiFetch("/countries")).resolves.toEqual([
      { code: "IN", name: "India" },
    ]);
  });

  it("sends a request body as JSON", async () => {
    server.use(
      http.post("/api/echo", async ({ request }) =>
        HttpResponse.json({
          contentType: request.headers.get("Content-Type"),
          body: await request.json(),
        }),
      ),
    );

    await expect(
      apiFetch("/echo", { method: "POST", json: { name: "Asha" } }),
    ).resolves.toEqual({
      contentType: "application/json",
      body: { name: "Asha" },
    });
  });

  it("throws an ApiError with field errors on a validation failure", async () => {
    server.use(
      http.post("/api/employees", () =>
        HttpResponse.json(
          { errors: { email: ["has already been taken"] } },
          { status: 422 },
        ),
      ),
    );

    const error = await apiFetch("/employees", {
      method: "POST",
      json: {},
    }).catch((e: unknown) => e);

    expect(error).toBeInstanceOf(ApiError);
    expect(error).toMatchObject({
      status: 422,
      fieldErrors: { email: ["has already been taken"] },
    });
  });

  it("throws an ApiError with no field errors when the body is not JSON", async () => {
    server.use(
      http.get(
        "/api/boom",
        () => new HttpResponse("Internal Server Error", { status: 500 }),
      ),
    );

    const error = await apiFetch("/boom").catch((e: unknown) => e);

    expect(error).toBeInstanceOf(ApiError);
    expect(error).toMatchObject({ status: 500, fieldErrors: {} });
  });
});
