const COUNTRIES_URL =
  "https://backendapi.huntlo.ai/api/v1/public/blog-leads/countries";

export async function GET(request: Request) {
  const incoming = new URL(request.url);
  const search = incoming.searchParams.get("search")?.trim() || "";
  const limitRaw = Number(incoming.searchParams.get("limit") || "20");
  const limit = Number.isFinite(limitRaw)
    ? Math.min(Math.max(Math.trunc(limitRaw), 1), 50)
    : 20;

  const upstreamUrl = new URL(COUNTRIES_URL);
  if (search) upstreamUrl.searchParams.set("search", search);
  upstreamUrl.searchParams.set("limit", String(limit));

  try {
    const upstream = await fetch(upstreamUrl, {
      headers: {
        accept: "application/json",
        "Accept-Language": "en-IN,en;q=0.9",
      },
      cache: "no-store",
    });

    const text = await upstream.text();
    return new Response(text || '{"success":false,"data":{"countries":[]}}', {
      status: upstream.status,
      headers: {
        "Content-Type":
          upstream.headers.get("content-type") ||
          "application/json; charset=utf-8",
      },
    });
  } catch {
    return Response.json(
      { success: false, error: "Could not load countries.", data: { countries: [] } },
      { status: 502 },
    );
  }
}
