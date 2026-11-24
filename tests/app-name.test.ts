import { describe, expect, it } from "vitest";
import { slugAppName } from "../src/app-name.js";

describe("slugAppName", () => {
	it("lowercases and collapses invalid characters", () => {
		expect(slugAppName("  My Calendar_App!! ")).toBe("my-calendar-app");
	});

	it("leaves room for the Dokploy suffix", () => {
		expect(slugAppName("a".repeat(80))).toHaveLength(56);
	});

	it("returns empty for names with no usable characters", () => {
		expect(slugAppName("***")).toBe("");
	});
});
