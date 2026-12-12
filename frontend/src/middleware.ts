import { NextResponse } from "next/server";
import type { NextRequest } from "next/server";

/** Stash the browser path so /job/view can resolve place URLs after rewrite. */
export function middleware(request: NextRequest) {
  const requestHeaders = new Headers(request.headers);
  requestHeaders.set("x-pathname", request.nextUrl.pathname);
  return NextResponse.next({
    request: { headers: requestHeaders },
  });
}

export const config = {
  matcher: ["/job/:path*"],
};
