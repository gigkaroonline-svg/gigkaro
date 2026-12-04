const BLOG_LEADS_URL =
  "https://portal-bd-prod.earlyjobs.ai/api/public/blog-leads";

const INTENTS = new Set(["job", "hiring", "others"]);

type BlogLeadBody = {
  name?: unknown;
  phoneCode?: unknown;
  phone?: unknown;
  email?: unknown;
  slug?: unknown;
  intent?: unknown;
};

function asTrimmedString(value: unknown) {
  return typeof value === "string" ? value.trim() : "";
}

export async function POST(request: Request) {
  let body: BlogLeadBody;
  try {
    body = (await request.json()) as BlogLeadBody;
  } catch {
    return Response.json({ error: "Invalid JSON body." }, { status: 400 });
  }

  const name = asTrimmedString(body.name);
  const phoneCode = asTrimmedString(body.phoneCode);
  const phone = asTrimmedString(body.phone).replace(/\D/g, "");
  const email = asTrimmedString(body.email);
  const slug = asTrimmedString(body.slug);
  const intent = asTrimmedString(body.intent);

  if (name.length < 2) {
    return Response.json({ error: "Name is required." }, { status: 400 });
  }
  if (!phoneCode.startsWith("+") || phoneCode.length < 2) {
    return Response.json({ error: "Dial code is required." }, { status: 400 });
  }
  if (phone.length < 7 || phone.length > 15) {
    return Response.json({ error: "Enter a valid mobile number." }, { status: 400 });
  }
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return Response.json({ error: "Enter a valid email." }, { status: 400 });
  }
  if (!slug) {
    return Response.json({ error: "Blog slug is required." }, { status: 400 });
  }
  if (!INTENTS.has(intent)) {
    return Response.json({ error: "Choose what you are looking for." }, { status: 400 });
  }

  const payload = {
    name,
    phoneCode,
    phone,
    email,
    slug,
    intent,
    origin: "gigkaro",
  };

  try {
    const upstream = await fetch(BLOG_LEADS_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
      cache: "no-store",
    });

    const text = await upstream.text();
    const contentType =
      upstream.headers.get("content-type") || "application/json; charset=utf-8";

    if (!text) {
      return new Response(null, {
        status: upstream.status,
        headers: { "Content-Type": contentType },
      });
    }

    return new Response(text, {
      status: upstream.status,
      headers: { "Content-Type": contentType },
    });
  } catch {
    return Response.json(
      { error: "Could not submit right now. Try again." },
      { status: 502 },
    );
  }
}
