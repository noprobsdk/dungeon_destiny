// Tests for the shared types and constants in packages/contracts that the
// gateway uses: the standard response format (DD-019) and the app version
// check (DD-023).
import { API_STATUSES, APP_HEADERS, APP_PLATFORMS, ERROR_CODES, VERSION_CHECK_RESULTS } from "@dungeon-destiny/contracts";
import type {
  ApiResponse,
  ApiStatus,
  AppPlatform,
  AppVersionData,
  ErrorCode,
  ResponseMeta,
  VersionCheckResult,
} from "@dungeon-destiny/contracts";
import { describe, expect, expectTypeOf, it } from "vitest";

describe("packages/contracts: standard response format", () => {
  it("exports the standard response type", () => {
    expect(API_STATUSES).toEqual(["ok", "error"]);
    expectTypeOf<ApiStatus>().toEqualTypeOf<"ok" | "error">();
    expectTypeOf<ApiResponse<null>>().toEqualTypeOf<{
      status: ApiStatus;
      code: ErrorCode | null;
      message: string;
      data: null;
      meta: ResponseMeta;
    }>();
    expectTypeOf<ResponseMeta>().toEqualTypeOf<{
      requestId: string;
      timestamp: string;
      service: string;
      environment: string;
      version: { id: string; tag: string; createdAt: string };
    }>();
  });

  it("defines the stable error codes used by /health", () => {
    expect(ERROR_CODES.NOT_FOUND).toBe("NOT_FOUND");
    expect(ERROR_CODES.METHOD_NOT_ALLOWED).toBe("METHOD_NOT_ALLOWED");
    // Other components add more codes, so this checks that these two are included.
    expectTypeOf<"NOT_FOUND" | "METHOD_NOT_ALLOWED">().toExtend<ErrorCode>();
  });
});

describe("packages/contracts: app version check", () => {
  it("defines the app headers and the android platform", () => {
    expect(APP_HEADERS).toEqual({ platform: "X-App-Platform", build: "X-App-Build" });
    expect(APP_PLATFORMS).toEqual(["android"]);
    expectTypeOf<AppPlatform>().toEqualTypeOf<"android">();
  });

  it("defines the /app/version data type", () => {
    expectTypeOf<AppVersionData>().toEqualTypeOf<{
      platform: AppPlatform;
      build: number;
      minimumBuild: number;
      recommendedBuild: number;
      supported: boolean;
      upToDate: boolean;
      updateUrl: string | null;
    }>();
  });

  it("defines the version check results written to the log", () => {
    expect(VERSION_CHECK_RESULTS).toEqual(["upToDate", "updateAvailable", "updateRequired", "invalidHeaders"]);
    expectTypeOf<VersionCheckResult>().toEqualTypeOf<
      "upToDate" | "updateAvailable" | "updateRequired" | "invalidHeaders"
    >();
  });

  it("defines the version check error codes", () => {
    expect(ERROR_CODES.INVALID_APP_HEADERS).toBe("INVALID_APP_HEADERS");
    expect(ERROR_CODES.APP_UPDATE_REQUIRED).toBe("APP_UPDATE_REQUIRED");
    expect(ERROR_CODES.SERVER_MISCONFIGURED).toBe("SERVER_MISCONFIGURED");
    expectTypeOf<"INVALID_APP_HEADERS" | "APP_UPDATE_REQUIRED" | "SERVER_MISCONFIGURED">().toExtend<ErrorCode>();
  });
});
