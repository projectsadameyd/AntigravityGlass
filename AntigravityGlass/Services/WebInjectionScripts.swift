import Foundation

@MainActor
enum WebInjectionScripts {
    static let styleElementID = "ag-glass-theme-style"
    static let messageHandlerName = "agGlassBridge"

    static func buildStyleCSS(settings: AppSettings) -> String {
        let clampedIntensity = max(0.0, min(1.0, settings.glassIntensity))
        let cardAlpha = 0.28 + (clampedIntensity * 0.44)
        let elevatedAlpha = 0.40 + (clampedIntensity * 0.42)
        let blurPx = Int(round(8.0 + clampedIntensity * 18.0))
        let borderAlpha = 0.08 + (clampedIntensity * 0.10)
        let accentHex = settings.accentTheme.hexString
        let fontFamily = settings.typographyStyle.cssFontFamily
        let transparentOuter = settings.shouldShowAnimatedCanvas

        let outerBackgroundCSS = transparentOuter
            ? "transparent !important"
            : "#07090C !important"

        return """
        :root {
          --ag-accent: \(accentHex);
          --ag-surface: rgba(11, 15, 20, \(String(format: "%.2f", cardAlpha)));
          --ag-surface-elevated: rgba(17, 22, 29, \(String(format: "%.2f", elevatedAlpha)));
          --ag-border: rgba(255, 255, 255, \(String(format: "%.2f", borderAlpha)));
          --ag-blur: \(blurPx)px;
          --ag-font: \(fontFamily);
          --ag-bottom-clearance: calc(env(safe-area-inset-bottom, 0px) + 98px);
          --ag-top-clearance: calc(env(safe-area-inset-top, 0px) + 60px);
        }

        html,
        body {
          background: \(outerBackgroundCSS);
          background-color: \(outerBackgroundCSS);
          color-scheme: dark;
          -webkit-font-smoothing: antialiased;
          -moz-osx-font-smoothing: grayscale;
          font-family: var(--ag-font);
          overscroll-behavior-y: contain;
          -webkit-tap-highlight-color: transparent;
        }

        body {
          padding-bottom: var(--ag-bottom-clearance) !important;
          box-sizing: border-box !important;
        }

        #root,
        #__next,
        main,
        [data-ag-shell="true"] {
          background-color: \(outerBackgroundCSS);
          background-image: none;
        }

        /* Keep primary scrollable chat/workspace views clear of floating bars */
        main,
        [role="main"],
        form[class*="composer"],
        [data-testid*="composer"] {
          scroll-padding-bottom: var(--ag-bottom-clearance);
        }

        /* Subtle glass refinement for cards, drawers, and composers without breaking React state */
        [role="dialog"],
        [data-radix-popper-content-wrapper] > *,
        pre,
        textarea,
        [class*="card"],
        [class*="panel"],
        [class*="message"],
        [class*="composer"] {
          border-color: var(--ag-border);
        }

        [role="dialog"],
        [data-radix-popper-content-wrapper] > *,
        pre {
          backdrop-filter: blur(var(--ag-blur)) saturate(140%);
          -webkit-backdrop-filter: blur(var(--ag-blur)) saturate(140%);
        }

        /* Crisp selection & caret highlight matching chosen theme accent */
        ::selection {
          background-color: color-mix(in srgb, var(--ag-accent) 42%, transparent);
          color: #FFFFFF;
        }

        input:focus-visible,
        textarea:focus-visible,
        button:focus-visible {
          outline: 1.5px solid var(--ag-accent);
          outline-offset: 1px;
        }

        /* Refined dark scrollbars */
        ::-webkit-scrollbar {
          width: 4px;
          height: 4px;
        }

        ::-webkit-scrollbar-track {
          background: transparent;
        }

        ::-webkit-scrollbar-thumb {
          background: rgba(255, 255, 255, 0.16);
          border-radius: 999px;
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

          function postMessage(payload) {
            try {
              if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers[HANDLER]) {
                window.webkit.messageHandlers[HANDLER].postMessage(payload);
              }
            } catch (_) {}
          }

          function applyThemeCSS(cssText) {
            if (typeof cssText === "string") {
              currentCSS = cssText;
            }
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
            const rect = el.getBoundingClientRect();
            const style = window.getComputedStyle(el);
            return rect.width > 0 && rect.height > 0 && style.visibility !== "hidden" && style.display !== "none";
          }

          function elementText(el) {
            if (!el) return "";
            return [
              el.innerText || "",
              el.textContent || "",
              el.getAttribute && (el.getAttribute("aria-label") || ""),
              el.getAttribute && (el.getAttribute("title") || ""),
              el.getAttribute && (el.getAttribute("data-testid") || "")
            ].join(" ").toLowerCase().trim();
          }

          function selectModel(displayName, keywords) {
            try {
              const kw = Array.isArray(keywords)
                ? keywords.map(function (k) { return String(k).toLowerCase(); })
                : [];
              const clickable = Array.from(document.querySelectorAll(
                "button, [role='button'], [role='combobox'], [role='option'], [role='menuitem'], [aria-haspopup]"
              )).filter(isVisible);

              // First check if the desired option is already visible in an open menu/picker
              const directOption = clickable.find(function (el) {
                const role = (el.getAttribute("role") || "").toLowerCase();
                if (role !== "option" && role !== "menuitem") return false;
                const txt = elementText(el);
                return kw.some(function (k) { return txt.includes(k); });
              });

              if (directOption) {
                directOption.click();
                postMessage({ type: "modelSwitch", matched: true, model: displayName });
                return { matched: true, stage: "direct" };
              }

              // Locate the model picker trigger button
              const trigger = clickable.find(function (el) {
                const txt = elementText(el);
                return txt.includes("model") ||
                  txt.includes("gemini") ||
                  txt.includes("antigravity ultra") ||
                  el.getAttribute("aria-haspopup") === "listbox" ||
                  el.getAttribute("aria-haspopup") === "menu";
              });

              if (!trigger) {
                postMessage({ type: "modelSwitch", matched: false, model: displayName });
                return { matched: false, stage: "trigger_not_found" };
              }

              trigger.click();

              // Wait briefly for the React popover/listbox to mount, then pick matching item
              window.setTimeout(function () {
                const options = Array.from(document.querySelectorAll(
                  "[role='option'], [role='menuitem'], [role='listbox'] button, [data-radix-popper-content-wrapper] button, [data-radix-popper-content-wrapper] [role='menuitem']"
                )).filter(isVisible);

                const match = options.find(function (el) {
                  const txt = elementText(el);
                  return kw.some(function (k) { return txt.includes(k); });
                });

                if (match) {
                  match.click();
                  postMessage({ type: "modelSwitch", matched: true, model: displayName });
                } else {
                  postMessage({ type: "modelSwitch", matched: false, model: displayName });
                }
              }, 240);

              return { matched: true, stage: "opened_picker" };
            } catch (err) {
              postMessage({ type: "modelSwitch", matched: false, model: displayName, error: String(err) });
              return { matched: false, stage: "error" };
            }
          }

          function navigateSection(section) {
            try {
              const target = String(section || "").toLowerCase();
              const terms = target === "agents"
                ? ["agents", "active agents", "runs", "tasks", "remote agents"]
                : target === "terminal"
                  ? ["terminal", "console", "shell", "output", "logs"]
                  : [];

              if (terms.length === 0) return { matched: false };

              const controls = Array.from(document.querySelectorAll(
                "a, button, [role='tab'], [role='button'], [role='link'], [role='menuitem']"
              )).filter(isVisible);

              const found = controls.find(function (el) {
                const txt = elementText(el);
                return terms.some(function (term) { return txt.includes(term); });
              });

              if (found) {
                found.click();
                postMessage({ type: "sectionJump", matched: true, section: target });
                return { matched: true, section: target };
              }

              postMessage({ type: "sectionJump", matched: false, section: target });
              return { matched: false, section: target };
            } catch (err) {
              postMessage({ type: "sectionJump", matched: false, section: String(section || ""), error: String(err) });
              return { matched: false };
            }
          }

          // Expose helper API safely on window
          window.__antigravityGlass = {
            version: "1.0.0",
            updateTheme: applyThemeCSS,
            selectModel: selectModel,
            navigateSection: navigateSection
          };

          applyThemeCSS(currentCSS);

          // Re-attach style tag if SPA hydration clears or replaces <head>
          if (!window.__agGlassObserverStarted && typeof MutationObserver !== "undefined") {
            window.__agGlassObserverStarted = true;
            const observer = new MutationObserver(function () {
              if (!document.getElementById(STYLE_ID)) {
                applyThemeCSS(currentCSS);
              }
            });
            const rootNode = document.documentElement || document.body;
            if (rootNode) {
              observer.observe(rootNode, { childList: true, subtree: true });
            }
          }
        })();
        """
    }

    static func updateThemeCall(settings: AppSettings) -> String {
        let cssLiteral = jsonStringLiteral(buildStyleCSS(settings: settings))
        return "if (window.__antigravityGlass && typeof window.__antigravityGlass.updateTheme === 'function') { window.__antigravityGlass.updateTheme(\(cssLiteral)); }"
    }

    static func selectModelCall(_ model: AIModelOption) -> String {
        let nameLiteral = jsonStringLiteral(model.displayName)
        let keywordsLiteral = jsonArrayLiteral(model.matchKeywords)
        return "if (window.__antigravityGlass && typeof window.__antigravityGlass.selectModel === 'function') { window.__antigravityGlass.selectModel(\(nameLiteral), \(keywordsLiteral)); } else { null; }"
    }

    static func navigateSectionCall(_ section: String) -> String {
        let sectionLiteral = jsonStringLiteral(section)
        return "if (window.__antigravityGlass && typeof window.__antigravityGlass.navigateSection === 'function') { window.__antigravityGlass.navigateSection(\(sectionLiteral)); } else { null; }"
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
