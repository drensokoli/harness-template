// Proves a screen shows what it is doing (docs/quality/FEEDBACK.md). It slows down or breaks the
// request and looks at the page, so "it works on my fast laptop" is not enough to pass.
//
//   await expectBusy(page, { action: page.getByRole("button", { name: "Rezervo" }), request: "**/api/v1/bookings", method: "POST" });
//   await expectRecovers(page, { action: book, request: "**/api/v1/bookings", method: "POST", keeps: [page.getByLabel("Emri")] });
//   await expectUploadProgress(page, { choose: () => input.setInputFiles(bigPhoto) });
//
// Each one leaves the page as it is after the action, so put it where the test would do the action.
import { expect, type Locator, type Page, type Route } from "@playwright/test";

export const BUSY = '[aria-busy="true"], [role="progressbar"]';

type Action = Locator | (() => Promise<unknown>);
type Target = {
  /** The control that starts it, or a function for anything that is not one click. */
  action: Action;
  /** The request the person waits for. */
  request: string | RegExp;
  method?: string;
};

const run = (a: Action) => (typeof a === "function" ? a() : a.click());
const busy = (page: Page) => page.locator(BUSY).filter({ visible: true });
const matches = (route: Route, method?: string) => !method || route.request().method() === method;

/** Something shows within `within` ms, stays until the answer comes, and a second press sends nothing. */
export async function expectBusy(
  page: Page,
  { action, request, method, within = 1000, hold = 2000 }: Target & { within?: number; hold?: number },
) {
  await expect(busy(page), "the page was already busy before the action").toHaveCount(0);
  let sent = 0;
  let release = () => {};
  const answered = new Promise<void>((r) => (release = r));
  const handler = async (route: Route) => {
    if (!matches(route, method)) return route.fallback();
    sent++;
    await answered;
    await route.fallback();
  };
  await page.route(request, handler);
  try {
    await run(action);
    await expect(busy(page).first(), `nothing on the page showed it was working within ${within} ms`).toBeVisible({ timeout: within });
    await expect.poll(() => sent, { message: `the action never sent ${method ?? ""} ${request}` }).toBeGreaterThan(0);
    // `force` presses even a disabled control, the way an impatient thumb does.
    if (typeof action !== "function") await action.click({ force: true, timeout: 500 }).catch(() => {});
    await page.waitForTimeout(hold);
    await expect(busy(page).first(), "the busy state disappeared before the answer came").toBeVisible({ timeout: 1 });
    if (typeof action !== "function") expect(sent, "a second press sent the request again").toBe(1);
  } finally {
    release();
  }
  await expect(busy(page), "still busy after the answer came").toHaveCount(0, { timeout: 10_000 });
  await page.unroute(request, handler);
}

/** The request fails: an alert shows, the spinner stops, the input is kept, and trying again sends it again. */
export async function expectRecovers(
  page: Page,
  { action, request, method, keeps = [], retry }: Target & { keeps?: Locator[]; retry?: Locator },
) {
  const before = await Promise.all(keeps.map((k) => k.inputValue()));
  const fail = (route: Route) => (matches(route, method) ? route.abort("connectionfailed") : route.fallback());
  await page.route(request, fail);
  await run(action);
  await expect(page.getByRole("alert").filter({ visible: true, hasText: /\S/ }).first(), "the failure was not shown (role=alert)").toBeVisible({ timeout: 15_000 });
  await expect(busy(page), "still busy after the request failed").toHaveCount(0);
  for (const [i, k] of keeps.entries()) await expect(k, "the input was lost").toHaveValue(before[i]!);
  await page.unroute(request, fail);
  const again = page.waitForRequest((r) => (!method || r.method() === method) && matchesUrl(r.url(), request), { timeout: 5000 });
  again.catch(() => {});
  await (retry ? retry.click({ timeout: 5000 }) : run(action));
  await again;
}

/** On a slow connection the upload bar moves. A bar stuck at 0, or none at all, fails. Chromium only. */
export async function expectUploadProgress(
  page: Page,
  { choose, bytesPerSecond = 100_000 }: { choose: () => Promise<unknown>; bytesPerSecond?: number },
) {
  const cdp = await page.context().newCDPSession(page);
  await cdp.send("Network.enable");
  await cdp.send("Network.emulateNetworkConditions", { offline: false, latency: 50, downloadThroughput: -1, uploadThroughput: bytesPerSecond });
  try {
    await choose();
    const bar = page.locator('[role="progressbar"][aria-valuenow]').filter({ visible: true }).first();
    await expect(bar, "no upload bar within 1 s").toBeVisible({ timeout: 1000 });
    const seen = new Set<number>();
    await expect
      .poll(async () => {
        const now = Number(await bar.getAttribute("aria-valuenow", { timeout: 200 }).catch(() => Number.NaN));
        if (now > 0 && now < 100) seen.add(now);
        return seen.size;
      }, { message: "the upload bar did not move (use a file of 1 MB or more)", timeout: 20_000, intervals: [100] })
      .toBeGreaterThan(1);
  } finally {
    await cdp.send("Network.emulateNetworkConditions", { offline: false, latency: 0, downloadThroughput: -1, uploadThroughput: -1 });
    await cdp.detach();
  }
}

function matchesUrl(url: string, pattern: string | RegExp) {
  if (pattern instanceof RegExp) return pattern.test(url);
  const glob = pattern.replace(/[.+^${}()|[\]\\]/g, "\\$&").replace(/\*\*/g, "\0").replace(/\*/g, "[^/]*").replace(/\?/g, ".").replace(/\0/g, ".*");
  return new RegExp(`^${glob}$`).test(url);
}
