import Foundation

@MainActor
enum WebInjectionScripts {
    static let styleElementID = "ag-glass-theme-style"
    static let messageHandlerName = "agNativeBridge"

    static func buildStyleCSS(settings: AppSettings) -> String {
        let clampedIntensity = max(0.0, min(1.0, settings.glassIntensity))
        let blurPx = Int(round(8.0 + clampedIntensity * 16.0))
        let borderAlpha = 0.08 + (clampedIntensity * 0.10)
        let accentHex = settings.accentTheme.hexString
        let fontFamily = settings.typographyStyle.cssFontFamily
        let transparentOuter = settings.shouldShowAnimatedCanvas
        let outerBackgroundCSS = transparentOuter ? "transparent !important" : "#0C0F14 !important"

        return """
        :root {
          --ag-accent: \(accentHex);
          --ag-border: rgba(255, 255, 255, \(String(format: "%.2f", borderAlpha)));
          --ag-blur: \(blurPx)px;
          --ag-font: \(fontFamily);
          --ag-top-clearance: calc(env(safe-area-inset-top, 0px) + 58px);
          --ag-bottom-clearance: calc(env(safe-area-inset-bottom, 0px) + 92px);
        }

        html,
        body {
          background: \(outerBackgroundCSS);
          background-color: \(outerBackgroundCSS);
          color-scheme: dark;
          font-family: var(--ag-font);
          -webkit-font-smoothing: antialiased;
          -moz-osx-font-smoothing: grayscale;
          -webkit-touch-callout: none;
          -webkit-tap-highlight-color: transparent;
          overscroll-behavior: none;
          touch-action: pan-x pan-y;
        }

        body {
          padding-top: 6px;
          padding-bottom: var(--ag-bottom-clearance) !important;
          box-sizing: border-box !important;
        }

        #root,
        #__next,
        main {
          background-color: \(outerBackgroundCSS);
        }

        /* Lock native feel by hiding browser scrollbars */
        ::-webkit-scrollbar {
          display: none;
          width: 0;
          height: 0;
        }

        [role="dialog"],
        pre {
          border-color: var(--ag-border);
          backdrop-filter: blur(var(--ag-blur)) saturate(140%);
          -webkit-backdrop-filter: blur(var(--ag-blur)) saturate(140%);
        }

        input:focus-visible,
        textarea:focus-visible,
        button:focus-visible {
          outline: 1.5px solid var(--ag-accent);
          outline-offset: 1px;
        }
        """
    }

    static func bootstrapScript(settings: AppSettings) -> String {
        let initialCSSLiteral = jsonStringLiteral(buildStyleCSS(settings: settings))
        let styleIDLiteral = jsonStringLiteral(styleElementID)
        let handlerLiteral = jsonStringLiteral(messageHandlerName)

        return """
        (function () {
          const STYLE_ID = \(styleIDLiteral);
          const HANDLER = \(handlerLiteral);
          let currentCSS = \(initialCSSLiteral);
          let syncTimer = null;
          let lastStateHash = "";
          let lastConversationsHash = "";
          let lastMessagesHash = "";

          function post(payload) {
            try {
              if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers[HANDLER]) {
                window.webkit.messageHandlers[HANDLER].postMessage(payload);
              }
            } catch (_) {}
          }

          function enforceViewportLock() {
            try {
              let vp = document.querySelector("meta[name='viewport']");
              if (!vp) {
                vp = document.createElement("meta");
                vp.name = "viewport";
                (document.head || document.documentElement).appendChild(vp);
              }
              const target = "width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover";
              if (vp.getAttribute("content") !== target) {
                vp.setAttribute("content", target);
              }
            } catch (_) {}
          }

          function applyThemeCSS(cssText) {
            if (typeof cssText === "string") {
              currentCSS = cssText;
            }
            enforceViewportLock();
            const host = document.head || document.documentElement;
            if (!host) return;
            let styleEl = document.getElementById(STYLE_ID);
            if (!styleEl) {
              styleEl = document.createElement("style");
              styleEl.id = STYLE_ID;
              styleEl.type = "text/css";
              host.appendChild(styleEl);
            }
            if (styleEl.textContent !== currentCSS) {
              styleEl.textContent = currentCSS;
            }
          }

          function isVisible(el) {
            if (!el || typeof el.getBoundingClientRect !== "function") return false;
            const r = el.getBoundingClientRect();
            const st = window.getComputedStyle(el);
            return r.width > 0 && r.height > 0 && st.visibility !== "hidden" && st.display !== "none";
          }

          function labelOf(el) {
            if (!el) return "";
            return [
              el.innerText || "",
              el.textContent || "",
              el.getAttribute && (el.getAttribute("aria-label") || ""),
              el.getAttribute && (el.getAttribute("title") || ""),
              el.getAttribute && (el.getAttribute("data-testid") || "")
            ].join(" ").replace(/\\s+/g, " ").trim().toLowerCase();
          }

          function isSignInPage() {
            const href = (window.location.href || "").toLowerCase();
            if (href.includes("accounts.google.com") || href.includes("/signin") || href.includes("servicelogin")) {
              return true;
            }
            const bodyTxt = (document.body ? (document.body.innerText || "") : "").slice(0, 1500).toLowerCase();
            const hasPassword = !!document.querySelector("input[type='password'], input[type='email']");
            if (hasPassword && (bodyTxt.includes("sign in") || bodyTxt.includes("choose an account"))) {
              return true;
            }
            return false;
          }

          function detectActiveComposer() {
            const candidates = Array.from(document.querySelectorAll(
              "textarea, [contenteditable='true'][role='textbox'], [contenteditable='true']"
            )).filter(isVisible);
            return candidates.length > 0 ? candidates[candidates.length - 1] : null;
          }

          function detectIsGenerating() {
            const buttons = Array.from(document.querySelectorAll("button, [role='button']")).filter(isVisible);
            return buttons.some(function (btn) {
              const t = labelOf(btn);
              return t === "stop" || t.includes("stop generating") || t.includes("cancel run") || t.includes("interrupt");
            });
          }

          function detectActiveTitle() {
            const h1 = document.querySelector("main h1, header h1, [role='main'] h1");
            if (h1 && isVisible(h1)) {
              const t = (h1.innerText || "").trim();
              if (t && t.length <= 64) return t;
            }
            const docTitle = (document.title || "").replace(/\\s*[-|–—]\\s*antigravity.*$/i, "").trim();
            if (docTitle && docTitle.toLowerCase() !== "antigravity" && docTitle.length <= 64) {
              return docTitle;
            }
            return "Antigravity";
          }

          function detectActiveModel() {
            const buttons = Array.from(document.querySelectorAll(
              "button, [role='combobox'], [aria-haspopup]"
            )).filter(isVisible);
            for (const b of buttons) {
              const t = (b.innerText || "").replace(/\\s+/g, " ").trim();
              const low = t.toLowerCase();
              if (t.length <= 42 && (low.includes("gemini") || low.includes("ultra") || low.includes("flash") || low.includes("pro"))) {
                return t;
              }
            }
            return "";
          }

          function extractMarkdownFromElement(el) {
            if (!el) return "";
            const parts = [];
            function walk(node) {
              if (!node) return;
              if (node.nodeType === Node.TEXT_NODE) {
                parts.push(node.nodeValue || "");
                return;
              }
              if (node.nodeType !== Node.ELEMENT_NODE) return;
              const tag = (node.tagName || "").toLowerCase();
              if (tag === "script" || tag === "style" || tag === "svg" || tag === "button") return;

              if (tag === "pre") {
                const codeEl = node.querySelector("code");
                const cls = codeEl ? (codeEl.className || "") : "";
                const langMatch = cls.match(/language-([a-zA-Z0-9_+-]+)/);
                const lang = langMatch ? langMatch[1] : "";
                const codeText = (codeEl ? codeEl.textContent : node.textContent) || "";
                parts.push("\\n\\n```" + lang + "\\n" + codeText.replace(/\\n$/, "") + "\\n```\\n\\n");
                return;
              }

              if (tag === "code" && (!node.parentElement || node.parentElement.tagName.toLowerCase() !== "pre")) {
                parts.push("`" + (node.textContent || "") + "`");
                return;
              }

              if (tag === "br") {
                parts.push("\\n");
                return;
              }

              const isBlock = ["p", "div", "li", "h1", "h2", "h3", "h4", "blockquote"].includes(tag);
              if (tag === "li") parts.push("\\n• ");
              else if (tag === "h1") parts.push("\\n# ");
              else if (tag === "h2") parts.push("\\n## ");
              else if (tag === "h3") parts.push("\\n### ");

              for (const child of node.childNodes) {
                walk(child);
              }
              if (isBlock) parts.push("\\n");
            }

            walk(el);
            return parts.join("").replace(/\\n{3,}/g, "\\n\\n").trim();
          }

          function scrapeConversations() {
            const seen = new Set();
            const items = [];
            const links = Array.from(document.querySelectorAll(
              "aside a, nav a, [role='navigation'] a, a[href*='/remote/'], a[href*='session'], a[href*='conversation']"
            )).filter(isVisible);

            for (const a of links) {
              const title = (a.innerText || "").replace(/\\s+/g, " ").trim();
              const href = a.getAttribute("href") || "";
              if (!title || title.length < 2 || title.length > 80) continue;
              const low = title.toLowerCase();
              if (["new chat", "settings", "sign out", "home", "help", "privacy", "terms"].includes(low)) continue;
              const key = title + "|" + href;
              if (seen.has(key)) continue;
              seen.add(key);

              items.push({
                id: href || ("conv-" + items.length),
                title: title,
                href: href,
                isActive: a.getAttribute("aria-current") === "page" || (href && window.location.pathname.includes(href))
              });
              if (items.length >= 25) break;
            }
            return items;
          }

          function detectApprovalPrompt() {
            const buttons = Array.from(document.querySelectorAll("button, [role='button']")).filter(isVisible);
            const approveBtn = buttons.find(function (b) {
              const t = labelOf(b);
              return t === "approve" || t === "allow" || t === "accept" || t.includes("approve action");
            });
            const denyBtn = buttons.find(function (b) {
              const t = labelOf(b);
              return t === "deny" || t === "reject" || t === "decline";
            });
            if (!approveBtn) return null;
            const container = approveBtn.closest("[role='dialog'], section, article, div") || approveBtn.parentElement;
            const preview = container ? (container.innerText || "").replace(/\\s+/g, " ").trim().slice(0, 180) : "Action approval requested";
            return {
              title: "Action Approval Required",
              commandPreview: preview,
              hasDeny: !!denyBtn
            };
          }

          function scrapeMessages() {
            const nodes = Array.from(document.querySelectorAll(
              "[data-message-author-role], [data-testid*='message'], [role='article'], article"
            )).filter(function (el) {
              if (!isVisible(el)) return false;
              // Skip elements nested inside an already-matched message node
              const parent = el.parentElement;
              if (parent && parent.closest("[data-message-author-role], [data-testid*='message']")) {
                return false;
              }
              return true;
            });

            const results = [];
            for (let i = 0; i < nodes.length; i++) {
              const el = nodes[i];
              const text = extractMarkdownFromElement(el);
              if (!text || text.length < 1) continue;

              const attrRole = (el.getAttribute("data-message-author-role") || "").toLowerCase();
              const cls = ((el.className || "") + " " + (el.getAttribute("data-testid") || "")).toLowerCase();
              let role = "assistant";
              if (attrRole.includes("user") || cls.includes("user-message") || cls.includes("human")) {
                role = "user";
              } else if (attrRole.includes("system")) {
                role = "system";
              }

              results.push({
                id: el.getAttribute("data-message-id") || ("dom-msg-" + i + "-" + role),
                role: role,
                text: text.slice(0, 16000)
              });
              if (results.length >= 60) break;
            }
            return results;
          }

          function syncAll() {
            try {
              const signIn = isSignInPage();
              const composer = detectActiveComposer();
              const isGenerating = detectIsGenerating();
              const activeTitle = detectActiveTitle();
              const activeModel = detectActiveModel();
              const statePayload = {
                type: "state",
                url: window.location.href || "",
                isSignedIn: !signIn && (window.location.hostname.includes("antigravity.google.com") && (!!composer || !document.body.innerText.toLowerCase().includes("sign in to continue"))),
                isSignInPage: signIn,
                hasComposer: !!composer,
                isGenerating: isGenerating,
                conversationTitle: activeTitle,
                activeModel: activeModel
              };
              const sHash = JSON.stringify(statePayload);
              if (sHash !== lastStateHash) {
                lastStateHash = sHash;
                post(statePayload);
              }

              if (!signIn) {
                const convs = scrapeConversations();
                const cHash = JSON.stringify(convs);
                if (cHash !== lastConversationsHash) {
                  lastConversationsHash = cHash;
                  post({ type: "conversations", items: convs });
                }

                const msgs = scrapeMessages();
                const approval = detectApprovalPrompt();
                const mPayload = { type: "messages", items: msgs, approval: approval, isGenerating: isGenerating };
                const mHash = JSON.stringify(mPayload);
                if (mHash !== lastMessagesHash) {
                  lastMessagesHash = mHash;
                  post(mPayload);
                }
              }
            } catch (_) {}
          }

          function scheduleSync() {
            if (syncTimer) window.clearTimeout(syncTimer);
            syncTimer = window.setTimeout(syncAll, 240);
          }

          function setNativeValue(input, value) {
            if (input.tagName.toLowerCase() === "textarea" || input.tagName.toLowerCase() === "input") {
              const proto = input.tagName.toLowerCase() === "textarea"
                ? window.HTMLTextAreaElement.prototype
                : window.HTMLInputElement.prototype;
              const setter = Object.getOwnPropertyDescriptor(proto, "value").set;
              if (setter) setter.call(input, value);
              else input.value = value;
              input.dispatchEvent(new Event("input", { bubbles: true }));
              input.dispatchEvent(new Event("change", { bubbles: true }));
            } else {
              input.focus();
              document.execCommand("selectAll", false, null);
              document.execCommand("insertText", false, value);
              input.dispatchEvent(new Event("input", { bubbles: true }));
            }
          }

          function sendMessage(text) {
            try {
              const composer = detectActiveComposer();
              if (!composer) {
                return { sent: false, reason: "no_composer" };
              }
              composer.focus();
              setNativeValue(composer, String(text || ""));

              window.setTimeout(function () {
                const form = composer.closest("form");
                const scope = form || document;
                const btns = Array.from(scope.querySelectorAll("button, [role='button']")).filter(isVisible);
                const sendBtn = btns.find(function (b) {
                  if (b.disabled || b.getAttribute("aria-disabled") === "true") return false;
                  const t = labelOf(b);
                  return t.includes("send") || t.includes("submit") || t.includes("run") || b.type === "submit";
                });
                if (sendBtn) {
                  sendBtn.click();
                } else {
                  composer.dispatchEvent(new KeyboardEvent("keydown", {
                    key: "Enter",
                    code: "Enter",
                    keyCode: 13,
                    which: 13,
                    bubbles: true
                  }));
                }
                scheduleSync();
              }, 90);

              return { sent: true };
            } catch (err) {
              return { sent: false, reason: String(err) };
            }
          }

          function stopGeneration() {
            const buttons = Array.from(document.querySelectorAll("button, [role='button']")).filter(isVisible);
            const stopBtn = buttons.find(function (b) {
              const t = labelOf(b);
              return t === "stop" || t.includes("stop generating") || t.includes("cancel run") || t.includes("interrupt");
            });
            if (stopBtn) {
              stopBtn.click();
              scheduleSync();
              return { stopped: true };
            }
            return { stopped: false };
          }

          function startNewChat() {
            const buttons = Array.from(document.querySelectorAll("a, button, [role='button']")).filter(isVisible);
            const btn = buttons.find(function (b) {
              const t = labelOf(b);
              return t.includes("new chat") || t.includes("new conversation") || t.includes("new agent") || t.includes("new task");
            });
            if (btn) {
              btn.click();
              scheduleSync();
              return { started: true, via: "button" };
            }
            return { started: false, via: "none" };
          }

          function openConversation(href, title) {
            const links = Array.from(document.querySelectorAll("a, button, [role='listitem']")).filter(isVisible);
            const match = links.find(function (el) {
              const h = el.getAttribute && (el.getAttribute("href") || "");
              if (href && h && h === href) return true;
              const txt = (el.innerText || "").replace(/\\s+/g, " ").trim().toLowerCase();
              return title && txt && txt.includes(String(title).toLowerCase());
            });
            if (match) {
              match.click();
              scheduleSync();
              return { opened: true };
            }
            if (href && href.startsWith("/")) {
              window.location.href = href;
              return { opened: true };
            }
            return { opened: false };
          }

          function respondApproval(approve) {
            const buttons = Array.from(document.querySelectorAll("button, [role='button']")).filter(isVisible);
            const targets = approve
              ? ["approve", "allow", "accept", "approve action", "confirm"]
              : ["deny", "reject", "decline", "cancel"];
            const match = buttons.find(function (b) {
              const t = labelOf(b);
              return targets.some(function (k) { return t === k || t.includes(k); });
            });
            if (match) {
              match.click();
              scheduleSync();
              return { clicked: true };
            }
            return { clicked: false };
          }

          function selectModel(displayName, keywords) {
            try {
              const kw = Array.isArray(keywords)
                ? keywords.map(function (k) { return String(k).toLowerCase(); })
                : [];
              const clickable = Array.from(document.querySelectorAll(
                "button, [role='button'], [role='combobox'], [role='option'], [role='menuitem'], [aria-haspopup]"
              )).filter(isVisible);

              const direct = clickable.find(function (el) {
                const role = (el.getAttribute("role") || "").toLowerCase();
                if (role !== "option" && role !== "menuitem") return false;
                const txt = labelOf(el);
                return kw.some(function (k) { return txt.includes(k); });
              });
              if (direct) {
                direct.click();
                post({ type: "modelSwitch", matched: true, model: displayName });
                return { matched: true };
              }

              const trigger = clickable.find(function (el) {
                const txt = labelOf(el);
                return txt.includes("model") || txt.includes("gemini") || txt.includes("antigravity ultra");
              });
              if (!trigger) {
                post({ type: "modelSwitch", matched: false, model: displayName });
                return { matched: false };
              }
              trigger.click();
              window.setTimeout(function () {
                const opts = Array.from(document.querySelectorAll(
                  "[role='option'], [role='menuitem'], [role='listbox'] button, [data-radix-popper-content-wrapper] button"
                )).filter(isVisible);
                const found = opts.find(function (el) {
                  const txt = labelOf(el);
                  return kw.some(function (k) { return txt.includes(k); });
                });
                if (found) {
                  found.click();
                  post({ type: "modelSwitch", matched: true, model: displayName });
                } else {
                  post({ type: "modelSwitch", matched: false, model: displayName });
                }
                scheduleSync();
              }, 240);
              return { matched: true };
            } catch (_) {
              post({ type: "modelSwitch", matched: false, model: displayName });
              return { matched: false };
            }
          }

          window.__agNativeBridge = {
            version: "2.0.0",
            updateTheme: applyThemeCSS,
            syncAll: syncAll,
            sendMessage: sendMessage,
            stopGeneration: stopGeneration,
            startNewChat: startNewChat,
            openConversation: openConversation,
            respondApproval: respondApproval,
            selectModel: selectModel
          };

          applyThemeCSS(currentCSS);
          scheduleSync();

          if (!window.__agObserverInstalled && typeof MutationObserver !== "undefined") {
            window.__agObserverInstalled = true;
            const obs = new MutationObserver(function () {
              if (!document.getElementById(STYLE_ID)) {
                applyThemeCSS(currentCSS);
              }
              scheduleSync();
            });
            const root = document.documentElement || document.body;
            if (root) obs.observe(root, { childList: true, subtree: true, characterData: true });
          }
          window.setInterval(syncAll, 2500);
        })();
        """
    }

    static func updateThemeCall(settings: AppSettings) -> String {
        let cssLiteral = jsonStringLiteral(buildStyleCSS(settings: settings))
        return "if (window.__agNativeBridge) { window.__agNativeBridge.updateTheme(\(cssLiteral)); }"
    }

    static func sendMessageCall(_ text: String) -> String {
        let textLiteral = jsonStringLiteral(text)
        return "if (window.__agNativeBridge) { window.__agNativeBridge.sendMessage(\(textLiteral)); } else { { sent: false, reason: 'bridge_unavailable' }; }"
    }

    static func stopGenerationCall() -> String {
        "if (window.__agNativeBridge) { window.__agNativeBridge.stopGeneration(); } else { { stopped: false }; }"
    }

    static func startNewChatCall() -> String {
        "if (window.__agNativeBridge) { window.__agNativeBridge.startNewChat(); } else { { started: false }; }"
    }

    static func openConversationCall(href: String, title: String) -> String {
        let h = jsonStringLiteral(href)
        let t = jsonStringLiteral(title)
        return "if (window.__agNativeBridge) { window.__agNativeBridge.openConversation(\(h), \(t)); } else { { opened: false }; }"
    }

    static func respondApprovalCall(approve: Bool) -> String {
        "if (window.__agNativeBridge) { window.__agNativeBridge.respondApproval(\(approve ? "true" : "false")); } else { { clicked: false }; }"
    }

    static func selectModelCall(_ model: AIModelOption) -> String {
        let nameLiteral = jsonStringLiteral(model.displayName)
        let keywordsLiteral = jsonArrayLiteral(model.matchKeywords)
        return "if (window.__agNativeBridge) { window.__agNativeBridge.selectModel(\(nameLiteral), \(keywordsLiteral)); } else { null; }"
    }

    static func syncNowCall() -> String {
        "if (window.__agNativeBridge) { window.__agNativeBridge.syncAll(); }"
    }

    private static func jsonStringLiteral(_ value: String) -> String {
        guard let data = try? JSONEncoder().encode(value),
              let string = String(data: data, encoding: .utf8) else {
            return "\"\""
        }
        return string
    }

    private static func jsonArrayLiteral(_ values: [String]) -> String {
        guard let data = try? JSONEncoder().encode(values),
              let string = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return string
    }
}
