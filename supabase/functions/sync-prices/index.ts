Deno.serve(async (_req) => {
  return new Response(
    JSON.stringify({
      ok: false,
      error: "Automatic MSE scraping is disabled. Prices must come from an authorized source or an admin CSV import.",
    }),
    { status: 501, headers: { "Content-Type": "application/json" } },
  );
});
