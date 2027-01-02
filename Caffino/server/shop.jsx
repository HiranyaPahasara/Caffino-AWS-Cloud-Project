import React, { useState as state, useEffect as effect, useRef } from "react";
import { createRoot } from "react-dom/client";
import {
  ArrowUpRight,
  ShoppingBag,
  UserRound,
  Plus,
  X,
  Search,
  Heart,
  ArrowRight,
  Coffee,
  MapPin,
  Clock,
  Check,
  Pencil,
  RefreshCw,
  Sparkles,
  Star,
  LogOut,
  Camera,
  BadgeCheck,
  ReceiptText,
} from "lucide-react";
function animatePour(canvas) {
  const ctx = canvas.getContext("2d"),
    tau = Math.PI * 2;
  const pad = 0;
  canvas.width = 800 + 4 * pad;
  canvas.height = 820;
  const c = ctx,
    clamp = (x) => Math.min(1, Math.max(0, x)),
    ease = (x) => ((x = clamp(x)), x * x * (3 - 2 * x));
  function gradient(g, p) {
    p.forEach((col, i) => g.addColorStop(i / (p.length - 1), col));
    return g;
  }
  const lin = (x, y, u, v, ...p) =>
    gradient(c.createLinearGradient(x, y, u, v), p);
  function disk(x, y, r, fill) {
    c.beginPath();
    c.arc(x, y, r, 0, tau);
    c.fillStyle = fill;
    c.fill();
  }
  function line(d, col, w) {
    c.strokeStyle = col;
    c.lineWidth = w;
    c.stroke(new Path2D(d));
  }
  function fill(d, col) {
    c.fillStyle = col;
    c.fill(new Path2D(d));
  }
  function frame(time) {
    const t = time - 0.37,
      approach = ease((time - 0.06) / 0.67),
      returning = ease((time - 3.15) / 0.68),
      tip = approach,
      untilt = returning;
    c.setTransform(2, 0, 0, 2, 0, 0);
    c.clearRect(0, 0, 400 + 2 * pad, 410);
    c.translate(pad, 0);
    c.lineJoin = c.lineCap = "round";
    const mix = ease((t - 0.64) / 1.22),
      leaf = ease((t - 1.22) / 1.18),
      finish = ease((t - 2.35) / 0.43),
      entry = ease(time / 0.38);
    const wiggle =
      Math.sin((t - 1.25) * 31) *
      ease((t - 1.15) * 4) *
      (1 - ease((t - 2.22) * 6));
    const hitX = 200 + wiggle * 10,
      hitY = 236 + 16 * ease((t - 0.67) / 0.55) - 66 * leaf + 102 * finish;
    c.save();
    c.translate(200, 235);
    const scale = 0.91 + 0.09 * entry;
    c.scale(scale, scale);
    disk(-2, 10, 119, "#14080277");
    disk(0, 0, 119, lin(-80, -92, 80, 104, "#fff9e7", "#d6b797", "#805337"));
    disk(
      0,
      -3,
      116,
      gradient(c.createRadialGradient(0, 0, 72, 0, 0, 117), [
        "#885635",
        "#d5b490",
        "#fff3d7",
        "#ebcbab",
      ]),
    );
    const ceramic = lin(
      -65,
      -90,
      45,
      89,
      "#fffceb",
      "#edcd9d",
      "#ae815a",
      "#fce6c3",
    );
    line("M80 -1 C151 -30 149 40 80 33", "#9c694a", 18);
    line("M80 -5 C151 -34 149 36 80 29", ceramic, 15);
    disk(0, 0, 96, ceramic);
    disk(0, -3, 93, "#fff7df");
    c.translate(0, -3);
    disk(
      0,
      0,
      87,
      gradient(c.createRadialGradient(-7, -5, 0, 0, 0, 87), [
        "#491908",
        "#5a2006",
        "#702907",
        "#903f0e",
        "#bd6821",
        "#da8a3a",
        "#69300e",
      ]),
    );
    c.save();
    c.clip();
    c.globalAlpha = mix;
    disk(
      0,
      0,
      87,
      gradient(c.createRadialGradient(0, 0, 0, 0, 0, 87), [
        "#f3c289",
        "#dd9548",
        "#b76523",
        "#aa5318",
        "#db8939",
        "#f5bb71",
        "#8f400e",
      ]),
    );
    c.globalAlpha = 1;
    for (let k = 0; k < 156; k++) {
      let a = k * 2.4 + t * 0.04,
        r = 77 + 7 * Math.cos(k * 11);
      disk(
        r * Math.cos(a),
        r * Math.sin(a),
        0.28 + (k % 6) * 0.21,
        k % 3 ? "#ffdfac80" : "#61250e88",
      );
    }
    let whirl = ease((t - 0.63) / 0.9);
    if (whirl > 0) {
      c.save();
      c.translate(0, 4);
      c.rotate(whirl * 1.8 + t * 0.32);
      c.scale(whirl, whirl);
      for (let j = 0; j < 4; j++) {
        c.rotate(tau / 4);
        c.globalAlpha = (0.62 - 0.58 * leaf) * (j % 2 ? 0.55 : 1);
        fill(
          "M0 0 C22 -58 87 -24 68 29 C74 5 47 -27 19 10 C-6 33 -23 19 0 0",
          lin(3, 0, 68, 28, "#ffefd2", "#f6c18a", "#fff2ca"),
        );
      }
      c.restore();
    }
    c.globalAlpha = 1;
    for (let i = 0; i < 4; i++) {
      let f = (t - 0.6 - i * 0.28) / 0.94;
      if (f > 0 && f < 1) {
        c.beginPath();
        c.ellipse(0, 5, 79 * f, 73 * f, 0, 0, tau);
        c.strokeStyle = "rgba(255,224,171," + 0.64 * (1 - f) + ")";
        c.lineWidth = 4 - 3 * f;
        c.stroke();
      }
    }
    for (let i = 0; i < 5; i++) {
      let a = ease((t - 1.16 - i * 0.19) / 0.42);
      if (a > 0)
        for (let sign of [-1, 1]) {
          c.save();
          c.translate(0, 50 - i * 15);
          c.scale(sign * a * (1 - i * 0.138), a * (1 - i * 0.035));
          fill("M0 0 C-11 -14 -48 -14 -58 -37 C-69 -8 -22 -9 0 6Z", "#eaaa5d");
          fill(
            "M0 0 C-12 -16 -45 -17 -56 -37 C-63 -11 -19 -10 0 3Z",
            lin(0, 0, -37, -31, "#ffe3b6", "#fff9e9"),
          );
          c.restore();
        }
    }
    let top = ease((t - 2.11) / 0.34);
    if (top) {
      c.save();
      c.translate(0, -25);
      c.scale(top, top);
      fill("M0 2C-47 -36 -7 -44 0 -26C8 -44 46 -36 0 2", "#fff4d8");
      c.restore();
    }
    if (finish) {
      let y = -38 + 104 * finish;
      fill("M0 -45 Q-5 -9 0 " + y + " Q5 -9 0 -45", "#fff4db");
    }
    c.restore();
    c.restore();
    {
      let x = 200 + wiggle * 10 + 48 * (1 - approach) + 48 * returning,
        y =
          128 + leaf * 17 + finish * 19 - 88 * (1 - approach) - 124 * returning;
      let width =
        (7.7 + 4 * Math.sin(t * 9) * 0.19 + 3 * leaf) * (1 - 0.71 * finish);
      let flow = ease((t - 0.39) / 0.24),
        tail = ease((t - 2.62) / 0.15);
      if (flow > 0 && tail < 1) {
        let coords = (f) => [
          x + (hitX - x) * f - 13 * Math.sin(f * Math.PI) * (1 - 0.72 * leaf),
          y + (hitY - y) * (0.22 * f + 0.78 * f * f),
        ];
        let lx = [],
          rx = [];
        for (let j = 0; j <= 36; j++) {
          let f = tail + ((flow - tail) * j) / 36,
            [u, v] = coords(f),
            w =
              width *
              (1 - tail * 0.88) *
              (1 - 0.6 * Math.sin(f * 2.5) + 0.36 * f ** 9);
          lx.push([u - w, v]);
          rx.push([u + w, v]);
        }
        let end = coords(flow);
        if (flow === 1) {
          c.save();
          c.translate(...end);
          c.scale(1, 0.74);
          disk(0, 0, width * 1.7, "#ffefc577");
          disk(0, 0, width * 1.17, "#fff5dd");
          c.restore();
        }
        c.beginPath();
        for (const pos of [...lx, ...rx.reverse()]) c.lineTo(...pos);
        c.closePath();
        c.fillStyle = lin(x, y, hitX, hitY, "#ffebbc", "#fffdf5", "#fff3d4");
        c.fill();
        disk(...end, width * 0.72 * (1 - tail), "#fff4d8");
      }
      c.save();
      c.translate(x, y);
      c.globalAlpha = 1;
      c.rotate(-0.08 - 0.96 * tip + 0.96 * untilt + 0.045 * wiggle);
      c.scale(0.81, 0.81);
      const metal = lin(
        6,
        0,
        118,
        0,
        "#a87551",
        "#f7dfbb",
        "#fff4d7",
        "#be8b63",
        "#80543b",
        "#ffda9b",
      );
      line("M98 4C153 -2 147 74 102 63", "#8e613e", 13);
      line("M98 3C153 -3 147 73 102 62", "#f2c995", 7);
      fill("M0 0L22 -10Q71 -30 108 0L116 81Q72 106 31 80L24 26Z", metal);
      fill("M0 0Q24 -6 32 -15C72 -35 132 -8 102 10Q66 28 30 9Z", "#6a3e2a");
      fill("M4 1Q20 -1 35 -7C65 -19 111 -5 102 8Q75 26 32 10Z", "#fff5d9");
      line("M0 0Q24 -6 32 -15C72 -35 132 -8 102 10Q66 28 30 9", "#ffedc9", 3);
      line("M34 79Q68 97 113 81", "#784832", 3);
      c.restore();
    }
  }
  return frame;
}
// Start the four-second, single-play pour independently of the menu request.
function startIntro() {
  const intro = document.getElementById("brew-intro");
  if (!intro) return;
  const root = document.getElementById("root");
  const reduce = matchMedia("(prefers-reduced-motion: reduce)");
  if (location.pathname !== "/" || location.hash || reduce.matches) {
    intro.remove();
    return;
  }
  root.inert = true;
  document.documentElement.classList.add("brewing");
  const film = document.createElement("canvas");
  film.setAttribute("aria-hidden", "true");
  let closing = false,
    fallback;
  function key(event) {
    if (event.key === "Escape") finish();
  }
  function finish() {
    if (closing) return;
    closing = true;

    clearTimeout(fallback);
    document.removeEventListener("keydown", key);
    intro.classList.add("finished");
    document.documentElement.classList.remove("brewing");
    root.inert = false;
    setTimeout(() => intro.remove(), 320);
  }
  intro.addEventListener("click", finish);
  document.addEventListener("keydown", key);
  fallback = setTimeout(finish, 6500);
  intro.querySelector(".brew-film").append(film);
  const draw = animatePour(film);
  intro.classList.add("playing");
  let begin;
  function step(now) {
    if (closing) return;
    begin ??= now;
    const elapsed = (now - begin) / 1000;
    draw(Math.min(elapsed, 3.85));
    if (elapsed < 4.25) requestAnimationFrame(step);
    else finish();
  }
  requestAnimationFrame(step);
}
startIntro();

const money = (n) => "Rs. " + n.toLocaleString("en-US"),
  cats = ["Hot", "Iced", "Bakery", "Food"],
  stages = ["Received", "Brewing", "Ready", "Collected"];
const options = [
  ["Small", "Regular +100", "Large +200"],
  ["Fresh milk", "Oat +120", "Black"],
  ["Single", "Double +100", "Triple +200"],
  ["None", "Light", "Regular", "Extra"],
];
const drink = (p) => cats.indexOf(p.category) < 2;
const price = (p, s) =>
  p.price + (drink(p) ? 100 * (s[0] + s[2]) + (s[1] === 1 ? 120 : 0) : 0);
const read = (key) => {
  try {
    return JSON.parse(localStorage.getItem(key)) || [];
  } catch {
    return [];
  }
};
async function api(route, body) {
  const res = await fetch(
    "/api/" + route,
    body
      ? {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(body),
        }
      : {},
  );
  const data = await res.json();
  if (!res.ok)
    throw Error(
      data.error ||
        {
          401: "Sign in again.",
          403: "Access denied.",
          409: "Please refresh and try again.",
        }[res.status] ||
        "Could not complete this request.",
    );
  return data;
}
async function compress(file) {
  if (!file) return;
  const img = await createImageBitmap(file),
    c = document.createElement("canvas"),
    size = Math.min(img.width, img.height);
  c.width = c.height = 560;
  c.getContext("2d").drawImage(
    img,
    (img.width - size) / 2,
    (img.height - size) / 2,
    size,
    size,
    0,
    0,
    560,
    560,
  );
  img.close();
  return c.toDataURL("image/jpeg", 0.78);
}
function Photo({ p }) {
  const i = p.id < 8 ? p.id : [0, 1, 4, 7][cats.indexOf(p.category)];
  return (
    <div
      className="photo"
      role="img"
      aria-label={p.name}
      style={
        p.image
          ? { backgroundImage: "url(" + p.image + ")", backgroundSize: "cover" }
          : {
              backgroundImage:
                "url(/" + (i < 4 ? "coffee" : "snack") + ".webp)",
              backgroundPosition:
                (i % 2 ? "100%" : "0") + " " + (i % 4 < 2 ? "0" : "100%"),
            }
      }
    />
  );
}
function Google({ client, login }) {
  const ref = useRef(),
    latest = useRef(login);
  latest.current = login;
  const [retry, again] = state(0),
    [status, setStatus] = state("loading");
  effect(() => {
    if (!client) return;
    let active = true,
      script;
    const fail = () => {
      if (active) setStatus("failed");
    };
    const timeout = setTimeout(fail, 12000);
    function show() {
      if (!active) return;
      try {
        const id = window.google.accounts.id;
        id.initialize({
          client_id: client,
          callback: (r) => latest.current(r),
          auto_select: false,
        });
        ref.current.replaceChildren();
        id.renderButton(ref.current, {
          theme: "outline",
          size: "large",
          shape: "pill",
          text: "signin_with",
        });
        clearTimeout(timeout);
        setStatus("ready");
      } catch {
        fail();
      }
    }
    setStatus("loading");
    if (window.google?.accounts?.id) show();
    else {
      script = document.createElement("script");
      script.src = "https://accounts.google.com/gsi/client";
      script.async = true;
      script.onload = show;
      script.onerror = fail;
      document.head.append(script);
    }
    return () => {
      active = false;
      clearTimeout(timeout);
      script?.remove();
    };
  }, [client, retry]);
  if (client === "")
    return (
      <p>
        Google sign-in needs a web client ID. Set GOOGLE_CLIENT_ID on the server
        and restart it.
      </p>
    );
  return (
    <div>
      <div ref={ref} />
      {status === "loading" && (
        <small role="status">Loading Google sign-in…</small>
      )}
      {status === "failed" && (
        <p role="alert">
          Couldn’t load Google sign-in. Check your connection or browser
          settings.{" "}
          <button type="button" onClick={() => again((n) => n + 1)}>
            Try again
          </button>
        </p>
      )}
    </div>
  );
}
function App() {
  const [catalog, setMenu] = state({ revision: 0, items: [] }),
    { items, revision } = catalog;
  const [me, setMe] = state({}),
    u = me.user,
    [modal, open] = state(""),
    [group, filter] = state("All"),
    [query, search] = state("");
  const [fav, like] = state(read("hearts")),
    [bag, setBag] = state(read("bag2")),
    [orders, list] = state([]),
    [staff, queue] = state([]);
  const [sel, choose] = state(0),
    p = items[sel],
    [s, opts] = state([0, 0, 0, 1]),
    [error, notify] = state(""),
    [loading, lock] = state(false),
    [heart, flip] = state(false),
    [answer, say] = state("");
  const [edit, draft] = state(null),
    [view, switchTo] = state("Orders"),
    [ready, done] = state(false);
  const admin = location.pathname === "/admin";
  const refresh = async () => {
    const c = await api("menu");
    setMenu((prev) => (prev.revision < c.revision ? c : prev));
  };
  const load = async () => {
    const m = await api("me");
    setMe(m);
    done(true);
    if (admin && m.user?.staff) queue(await api("staff"));
  };
  const run = async (fn) => {
    if (loading) return;
    lock(true);
    notify("");
    try {
      await fn();
    } catch (e) {
      notify(e.message);
      refresh().catch(() => {});
    } finally {
      lock(false);
    }
  };
  effect(() => {
    run(() => Promise.all([load(), refresh()]));
  }, []);
  effect(() => {
    const poll = () => {
      if (document.hidden || loading) return;
      refresh().catch(() => {});
      if (admin && u?.staff)
        api("staff")
          .then(queue)
          .catch(() => {
            queue([]);
            setMe({});
          });
      if (modal === "orders")
        api("orders")
          .then(list)
          .catch(() => {});
    };
    const t = setInterval(poll, admin || modal === "orders" ? 12000 : 30000);
    window.addEventListener("focus", poll);
    return () => {
      clearInterval(t);
      window.removeEventListener("focus", poll);
    };
  }, [modal, loading, u]);
  effect(() => {
    const esc = (e) => {
      if (e.key === "Escape") open("");
    };
    window.addEventListener("keydown", esc);
    document.body.style.overflow = modal ? "hidden" : "";
    return () => window.removeEventListener("keydown", esc);
  }, [modal]);
  effect(() => {
    if (error) {
      const t = setTimeout(() => notify(""), 5500);
      return () => clearTimeout(t);
    }
  }, [error]);
  const cart = (a) => {
    setBag(a);
    localStorage.setItem("bag2", JSON.stringify(a));
  };
  const mine = () =>
    run(async () => {
      list(await api("orders"));
      open("orders");
    });
  const toggle = (id) => {
    const a = fav.includes(id) ? fav.filter((i) => i !== id) : [...fav, id];
    like(a);
    localStorage.setItem("hearts", JSON.stringify(a));
  };
  const detail = (i) => {
    choose(i);
    opts([0, i === 2 ? 2 : 0, 0, i === 2 ? 0 : 1]);
    open("detail");
  };
  const records = (rows, isAdmin = false) => (
    <>
      {!rows.length && <p>No orders here yet.</p>}
      {rows.map((o) => (
        <article className="ticket" key={o.id}>
          <div className="line">
            <strong>#{o.id}</strong>
            <b>{o.status}</b>
          </div>
          <h3>{o.name}</h3>
          <p>
            {o.pickup} · {new Date(o.at).toLocaleString()}
          </p>
          {o.items.map((v, j) => (
            <p key={j}>
              {v.name || items[v.i]?.name}{" "}
              {["Hot", "Iced"].includes(v.category || items[v.i]?.category) &&
                " · " +
                  v.s
                    .map((n, k) =>
                      v.i === 6 && k === 2 ? null : options[k][n],
                    )
                    .filter(Boolean)
                    .join(" / ")}
            </p>
          ))}
          <div className="line">
            <strong>{money(o.total)}</strong>
            {isAdmin && o.status !== "Collected" && (
              <button
                className="cta"
                disabled={loading}
                onClick={() =>
                  run(async () => {
                    await api("staff", { id: o.id, status: o.status });
                    queue(await api("staff"));
                  })
                }
              >
                Mark {stages[stages.indexOf(o.status) + 1]}
              </button>
            )}
          </div>
        </article>
      ))}
    </>
  );
  const [preview, setPreview] = state(null);
  effect(() => {
    setPreview(null);
  }, [modal, u?.sub]);
  const profile = (
    <>
      <h2>{u ? "My profile" : "Welcome back"}</h2>
      {u ? (
        <>
          <div className="member">
            {(preview ?? u.photo) ? (
              <img
                className="avatar"
                referrerPolicy="no-referrer"
                src={preview ?? u.photo}
                alt="Profile"
              />
            ) : (
              <span className="initial">{u.name?.slice(0, 1)}</span>
            )}
            <div>
              <small>
                <BadgeCheck />
                {u.staff ? "Shop staff" : "Caffino member"}
              </small>
              <h3>{u.name}</h3>
              <span>Signed in with Google</span>
            </div>
          </div>
          <div className="memberActions">
            <button onClick={mine} disabled={loading}>
              <ReceiptText /> My orders
            </button>
            <button
              disabled={loading}
              onClick={() =>
                run(async () => {
                  await api("logout", {});
                  location.replace("/");
                })
              }
            >
              <LogOut /> Log out
            </button>
          </div>
          <h3 className="editTitle">Account details</h3>
          <div className="identity">
            <span>Google account</span>
            <strong>{u.email}</strong>
          </div>
          <form
            onSubmit={(e) => {
              e.preventDefault();
              const fd = new FormData(e.target);
              run(async () => {
                const body = { name: fd.get("name") },
                  file = fd.get("photo");
                if (file.size) body.photo = await compress(file);
                else if (fd.has("resetPhoto")) body.photo = "";
                setMe({ ...me, user: await api("profile", body) });
                setPreview(null);
                e.target.reset();
                notify("Profile saved");
              });
            }}
          >
            <label>
              Display name
              <input
                name="name"
                maxLength="40"
                required
                key={u.name}
                defaultValue={u.name}
              />
            </label>
            <label>
              <span className="photoLabel">
                <Camera /> Change profile photo
              </span>
              <input
                type="file"
                name="photo"
                accept="image/*"
                onChange={async (e) => {
                  const input = e.currentTarget,
                    file = input.files[0];
                  setPreview(null);
                  if (file) {
                    input.form.elements.resetPhoto.checked = false;
                    try {
                      const data = await compress(file);
                      if (input.files[0] === file) setPreview(data);
                    } catch {
                      input.value = "";
                      notify("Choose a readable image.");
                    }
                  }
                }}
              />
            </label>
            <label>
              <input
                type="checkbox"
                name="resetPhoto"
                onChange={(e) => {
                  if (e.target.checked) {
                    e.target.form.elements.photo.value = "";
                    setPreview(u.picture || "");
                  } else setPreview(null);
                }}
              />{" "}
              Restore Google photo
            </label>
            <button disabled={loading} className="cta">
              Save profile
            </button>
          </form>
          {u.staff && (
            <a className="link" href="/admin">
              Open staff panel ↗
            </a>
          )}
        </>
      ) : (
        <>
          <p>
            Use your Google account to see orders from your phone and the web.
          </p>
          <Google
            client={me.client}
            login={(r) =>
              run(async () => {
                await api("login", { token: r.credential });
                await load();
                open(admin ? "" : "profile");
              })
            }
          />
        </>
      )}
    </>
  );
  const editForm = edit && (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        const fd = new FormData(e.target);
        run(async () => {
          const file = fd.get("photo");
          const data = {
            ...edit,
            name: fd.get("name"),
            note: fd.get("note"),
            price: Number(fd.get("price")),
            category: fd.get("category"),
            available: fd.has("active"),
          };
          if (file.size) data.photo = await compress(file);
          setMenu(await api("menu", data));
          open("");
          notify("Menu published");
        });
      }}
    >
      <h2>{edit.id == null ? "New item" : "Edit item"}</h2>
      <label>
        Name
        <input required maxLength="40" name="name" defaultValue={edit.name} />
      </label>
      <label>
        Description
        <input required maxLength="120" name="note" defaultValue={edit.note} />
      </label>
      <label>
        Price in rupees
        <input
          type="number"
          min="1"
          max="1000000"
          required
          name="price"
          defaultValue={edit.price}
        />
      </label>
      <label>
        Category
        <select name="category" defaultValue={edit.category}>
          {cats.slice(0, edit.id === 6 ? 2 : 4).map((x) => (
            <option key={x}>{x}</option>
          ))}
        </select>
      </label>
      <label>
        Square product photo
        <input type="file" name="photo" accept="image/*" />
      </label>
      <label>
        <input type="checkbox" name="active" defaultChecked={edit.available} />{" "}
        Available to order
      </label>
      <button className="cta" disabled={loading}>
        Publish menu
      </button>
    </form>
  );
  const showEdit = (x) => {
    draft({ ...x, revision });
    open("edit");
  };
  const count = orders.filter((o) => o.status === "Collected").length;
  const shown = items.filter(
    (x) =>
      x.available &&
      (group === "All" ||
        x.category === group ||
        (group === "Favorites" && fav.includes(x.id))) &&
      (x.name + " " + x.note).toLowerCase().includes(query.toLowerCase()),
  );
  return (
    <>
      <header>
        <a className="logo" href="/">
          <img width="30" src="/bean.png" />
          CAFFINO
        </a>
        {!admin && (
          <nav>
            <a href="#menu">Menu</a>
            <button onClick={mine}>My orders</button>
            <button onClick={() => open("ai")}>
              <Sparkles /> BrewAI
            </button>
          </nav>
        )}
        <div className="tools">
          <button
            className="profileEntry"
            aria-label="Profile"
            title="My profile"
            onClick={() => open("profile")}
          >
            {u?.photo ? (
              <img
                src={u.photo}
                referrerPolicy="no-referrer"
                alt=""
                className="small"
              />
            ) : (
              <UserRound />
            )}
            <span>{u ? "My profile" : "Sign in"}</span>
          </button>
          {!admin && (
            <button className="cta" onClick={() => open("bag")}>
              <ShoppingBag />
              Bag · {bag.length}
            </button>
          )}
        </div>
      </header>
      <main>
        {admin ? (
          !ready ? (
            <p>Checking access…</p>
          ) : !u?.staff ? (
            <section className="ticket">
              {u ? (
                <>
                  <h2>Staff only</h2>
                  <p>Use the shop owner’s Google account.</p>
                </>
              ) : null}
              {profile}
            </section>
          ) : (
            <>
              <div className="line">
                <h1>Shop desk</h1>
                <button onClick={() => run(load)}>
                  <RefreshCw />
                  Refresh
                </button>
              </div>
              <div className="filters">
                {["Orders", "Products"].map((x) => (
                  <button
                    key={x}
                    className={view === x ? "chosen" : ""}
                    onClick={() => switchTo(x)}
                  >
                    {x}
                  </button>
                ))}
              </div>
              {view === "Products" ? (
                <>
                  <button
                    className="cta"
                    onClick={() => showEdit({ available: true })}
                  >
                    <Plus /> Add item
                  </button>
                  <div className="grid">
                    {items.map((x) => (
                      <article className="ticket" key={x.id}>
                        <Photo p={x} />
                        <h3>{x.name}</h3>
                        <p>
                          {money(x.price)} ·{" "}
                          {x.available ? "Available" : "Hidden"}
                        </p>
                        <button onClick={() => showEdit(x)}>
                          <Pencil /> Edit
                        </button>
                      </article>
                    ))}
                  </div>
                </>
              ) : (
                <>
                  <p>
                    {staff.filter((o) => o.status !== "Collected").length} open
                    orders ·{" "}
                    {staff.filter((o) => o.status === "Collected").length}{" "}
                    collected
                  </p>
                  <div className="grid">{records(staff, true)}</div>
                </>
              )}
            </>
          )
        ) : (
          <>
            <section className="hero">
              <div>
                <div className="eyebrow">
                  <MapPin /> Colombo 07 &nbsp; / &nbsp; Coffee House
                </div>
                <h1>
                  Good coffee.
                  <br />
                  <em>Your way.</em>
                </h1>
                <p>
                  Choose your cup, make it yours and pick it up at the counter.
                </p>
                <a className="cta" href="#menu">
                  Explore menu <ArrowUpRight />
                </a>
              </div>
              <button
                className="latte"
                aria-label="Change latte art"
                aria-pressed={heart}
                title="Tap to switch between a rosetta and a heart"
                onClick={() => flip(!heart)}
              >
                <span className="ceramic" aria-hidden="true">
                  <img src="/latte8.webp" alt="" fetchPriority="high" />
                  <img className="heartLayer" src="/heart8.webp" alt="" />
                  <picture key={heart ? "heart" : "leaf"}>
                    <source
                      media="(prefers-reduced-motion: reduce)"
                      srcSet="data:image/gif;base64,R0lGODlhAQABAAD/ACwAAAAAAQABAAACADs="
                    />
                    <img
                      className="coffeeFlow"
                      alt=""
                      src={heart ? "/heart9.webp" : "/latte9.webp"}
                    />
                  </picture>
                </span>
                <span className="latteHint">
                  <RefreshCw /> Tap for latte art
                </span>
                <img
                  className="heat"
                  src="/mist8.webp"
                  alt=""
                  aria-hidden="true"
                />
              </button>
              <div className="stamp">
                ★ CAFFINO ★<Coffee /> FRESH BREW
              </div>
            </section>
            <section id="menu">
              <div className="line">
                <h2>Our menu</h2>
                <div className="search">
                  <Search />
                  <input
                    value={query}
                    onChange={(e) => search(e.target.value)}
                    placeholder="Search menu"
                  />
                </div>
              </div>
              <div className="filters">
                {["All", ...cats, "Favorites"].map((x) => (
                  <button
                    key={x}
                    className={group === x ? "chosen" : ""}
                    onClick={() => filter(x)}
                  >
                    {x === "Favorites" && <Heart />}
                    {x}
                  </button>
                ))}
              </div>
              <div className="grid">
                {shown.map((x) => (
                  <article className="product" key={x.id}>
                    <button className="pic" onClick={() => detail(x.id)}>
                      <Photo p={x} />
                    </button>
                    <button
                      className="heart"
                      aria-label="Favorite"
                      onClick={() => toggle(x.id)}
                    >
                      <Heart
                        fill={fav.includes(x.id) ? "currentColor" : "none"}
                      />
                    </button>
                    <h3>{x.name}</h3>
                    <p>{x.note}</p>
                    <div className="line">
                      <strong>{money(x.price)}</strong>
                      <button className="cta" onClick={() => detail(x.id)}>
                        <Plus /> Add
                      </button>
                    </div>
                  </article>
                ))}
              </div>
              {!shown.length && (
                <p>{revision ? "No matching items." : "Loading menu…"}</p>
              )}
            </section>
          </>
        )}
      </main>
      <footer>
        Caffino Coffee House · Colombo 07<a href="/admin">Staff sign-in</a>
      </footer>
      {modal && (
        <div
          className="shade"
          onClick={(e) => e.target === e.currentTarget && open("")}
        >
          <section className="sheet" role="dialog" aria-modal="true">
            <button
              aria-label="Close"
              className="close"
              onClick={() => open("")}
            >
              <X />
            </button>
            {modal === "profile" && profile}
            {modal === "edit" && editForm}
            {modal === "orders" && (
              <>
                <h2>My orders</h2>
                <p>
                  Coffee Passport · {count} stamps · {Math.floor(count / 10)}{" "}
                  full cards
                </p>
                <p>One stamp per collected order. Ten complete a card.</p>
                {records(orders)}
              </>
            )}
            {modal === "detail" && p && (
              <>
                <Photo p={p} />
                <h2>{p.name}</h2>
                <p>{p.note}</p>
                {drink(p) &&
                  options.map((row, j) =>
                    sel === 6 && j === 2 ? null : (
                      <div key={j}>
                        <b>{["Size", "Milk", "Espresso", "Sweetness"][j]}</b>
                        <div className="filters">
                          {row.map((x, k) =>
                            sel === 6 && j === 1 && k === 2 ? null : (
                              <button
                                className={s[j] === k ? "chosen" : ""}
                                key={x}
                                onClick={() =>
                                  opts(s.map((a, i) => (i === j ? k : a)))
                                }
                              >
                                {x}
                              </button>
                            ),
                          )}
                        </div>
                      </div>
                    ),
                  )}
                <button
                  disabled={!p.available || bag.length >= 25}
                  className="cta"
                  onClick={() => {
                    cart([...bag, { i: sel, s }]);
                    open("bag");
                  }}
                >
                  {p.available
                    ? "Add to bag · " + money(price(p, s))
                    : "Unavailable"}
                </button>
              </>
            )}
            {modal === "bag" && (
              <>
                <h2>Your bag</h2>
                {!bag.length ? (
                  <p>Your bag is empty.</p>
                ) : (
                  <form
                    onSubmit={(e) => {
                      e.preventDefault();
                      const fd = new FormData(e.target);
                      run(async () => {
                        const o = await api("orders", {
                          items: bag,
                          account: u?.sub,
                          name: fd.get("name"),
                          pickup: fd.get("pickup"),
                          revision,
                        });
                        cart([]);
                        list([o]);
                        open("receipt");
                      });
                    }}
                  >
                    {bag.map((v, k) => {
                      const x = items[v.i];
                      return (
                        <div className="line" key={k}>
                          {x?.available
                            ? x.name + " · " + money(price(x, v.s))
                            : "Unavailable"}
                          <button
                            type="button"
                            aria-label="Remove"
                            onClick={() => cart(bag.filter((_, j) => j !== k))}
                          >
                            <X />
                          </button>
                        </div>
                      );
                    })}
                    <label>
                      Pickup name
                      <input
                        name="name"
                        required
                        maxLength="40"
                        defaultValue={u?.name}
                      />
                    </label>
                    <label>
                      Pickup time
                      <select name="pickup">
                        {["ASAP", "In 20 minutes", "In 40 minutes"].map((t) => (
                          <option key={t}>{t}</option>
                        ))}
                      </select>
                    </label>
                    <p>Pay at pickup</p>
                    <button
                      className="cta"
                      disabled={
                        loading || bag.some((v) => !items[v.i]?.available)
                      }
                    >
                      Place order ·{" "}
                      {money(
                        bag.reduce(
                          (a, v) =>
                            a + (items[v.i] ? price(items[v.i], v.s) : 0),
                          0,
                        ),
                      )}
                    </button>
                  </form>
                )}
              </>
            )}
            {modal === "receipt" && (
              <>
                <h2>Pickup confirmed</h2>
                {records(orders)}
              </>
            )}
            {modal === "ai" && (
              <>
                <h2>BrewAI</h2>
                <p>
                  {me.aiEnabled && u
                    ? "Ask your barista"
                    : "Menu search · online AI unavailable or signed out"}
                </p>
                <form
                  onSubmit={(e) => {
                    e.preventDefault();
                    const question = new FormData(e.target).get("q");
                    if (me.aiEnabled && u)
                      run(async () =>
                        say((await api("ai", { question })).answer),
                      );
                    else {
                      search(question);
                      filter("All");
                      open("");
                      location.hash = "menu";
                    }
                  }}
                >
                  <input
                    name="q"
                    maxLength="500"
                    required
                    placeholder="Try mocha"
                  />
                  <button className="cta" disabled={loading}>
                    {me.aiEnabled && u ? "Ask" : "Search"}
                  </button>
                </form>
                <p>{answer}</p>
              </>
            )}
          </section>
        </div>
      )}
      {error && <div role="status">{error}</div>}
    </>
  );
}
createRoot(document.getElementById("root")).render(<App />);
