import { screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { renderRoute } from "./test/render";

describe("routes", () => {
  it("shows the application name on the home page", async () => {
    renderRoute("/");

    expect(
      await screen.findByRole("heading", { name: "ACME Salary Manager" }),
    ).toBeInTheDocument();
  });

  it("shows a not found page for an unknown path", async () => {
    renderRoute("/no-such-page");

    expect(
      await screen.findByRole("heading", { name: "Page not found" }),
    ).toBeInTheDocument();
    expect(
      screen.getByRole("link", { name: "Go to the home page" }),
    ).toHaveAttribute("href", "/");
  });
});
