const initializeUiEnhancements = () => {
  document.querySelectorAll("[data-copy-text]").forEach((button) => {
    if (button.dataset.initialized === "true") return;
    button.dataset.initialized = "true";

    button.addEventListener("click", async () => {
      const text = button.dataset.copyText;
      const feedback = button.parentElement.querySelector("[data-copy-feedback]");
      const label = button.querySelector("span");
      const originalLabel = button.dataset.copyLabel || label?.textContent || "Copiar código";

      try {
        await navigator.clipboard.writeText(text);
        if (label) label.textContent = "Código copiado";
        if (feedback) feedback.classList.remove("hidden");

        window.setTimeout(() => {
          if (label) label.textContent = originalLabel;
          if (feedback) feedback.classList.add("hidden");
        }, 2000);
      } catch (_) {}
    });
  });

  document.querySelectorAll("[data-system-alert]").forEach((alert) => {
    if (alert.dataset.initialized === "true") return;
    alert.dataset.initialized = "true";

    const duration = Number(alert.dataset.alertDuration || 6000);
    const bar = alert.querySelector("[data-alert-bar]");

    if (bar) {
      requestAnimationFrame(() => {
        bar.style.transition = `width ${duration}ms linear`;
        bar.style.width = "0%";
      });
    }

    window.setTimeout(() => {
      alert.style.transition = "opacity 300ms ease, transform 300ms ease";
      alert.style.opacity = "0";
      alert.style.transform = "translateY(-8px)";
      window.setTimeout(() => alert.remove(), 300);
    }, duration);
  });

  document.querySelectorAll("[data-atividade-form]").forEach((form) => {
    if (form.dataset.initialized === "true") return;
    form.dataset.initialized = "true";

    const activeBackground = "var(--action-primary-soft)";
    const activeBorder = "var(--action-primary)";
    const inactiveBackground = "var(--app-bg)";
    const inactiveBorder = "var(--border-subtle)";
    const tipoOptions = Array.from(form.querySelectorAll('[data-atividade-tipo-option="true"]'));
    const tipoCards = Array.from(form.querySelectorAll('[data-atividade-tipo-card="true"]'));
    const questionList = form.querySelector("[data-question-list]");
    const addQuestionButton = form.querySelector("[data-add-question]");

    const currentTipo = () => {
      const selected = tipoOptions.find((option) => option.checked);
      return selected?.value || form.dataset.atividadeTipo || "leitura";
    };

    const syncTypeCards = () => {
      const tipo = currentTipo();

      tipoCards.forEach((card) => {
        const selected = card.dataset.atividadeTipoValue === tipo;
        card.style.borderColor = selected ? activeBorder : inactiveBorder;
        card.style.backgroundColor = selected ? activeBackground : inactiveBackground;
      });

      form.querySelectorAll("[data-tipo-panel]").forEach((panel) => {
        panel.classList.toggle("hidden", panel.dataset.tipoPanel !== tipo);
      });

      form.querySelectorAll("[data-question-item]").forEach((item) => {
        item.querySelectorAll("[data-question-fields='leitura']").forEach((section) => {
          section.classList.toggle("hidden", !(tipo === "leitura" || tipo === "foco"));
        });
        item.querySelectorAll("[data-question-fields='foco']").forEach((section) => {
          section.classList.toggle("hidden", tipo !== "foco");
        });
        item.querySelectorAll("[data-question-fields='desafio']").forEach((section) => {
          section.classList.toggle("hidden", tipo !== "desafio");
        });
      });
    };

    const updateQuestionState = () => {
      const items = Array.from(form.querySelectorAll("[data-question-item]"));
      items.forEach((item, index) => {
        item.dataset.questionIndex = String(index);
        item.querySelectorAll("[data-question-number]").forEach((node) => {
          node.textContent = String(index + 1);
        });
        item.querySelectorAll("input, textarea, select").forEach((input) => {
          if (!input.name) return;
          input.name = input.name.replace(/perguntas_form\]\[\d+\]/, `perguntas_form][${index}]`);
        });
      });

      items.forEach((item) => {
        const removeButton = item.querySelector("[data-remove-question]");
        if (removeButton) removeButton.disabled = items.length === 1;
      });

      syncTypeCards();
    };

    const bindRemoveButtons = () => {
      form.querySelectorAll("[data-remove-question]").forEach((button) => {
        if (button.dataset.bound === "true") return;
        button.dataset.bound = "true";
        button.addEventListener("click", () => {
          const items = form.querySelectorAll("[data-question-item]");
          if (items.length <= 1) return;
          button.closest("[data-question-item]")?.remove();
          updateQuestionState();
        });
      });
    };

    addQuestionButton?.addEventListener("click", () => {
      const tipo = currentTipo();
      const template = form.querySelector(`[data-question-template="${tipo}"]`);
      if (!template || !questionList) return;

      const index = questionList.querySelectorAll("[data-question-item]").length;
      const html = template.innerHTML
        .replaceAll("__INDEX__", String(index))
        .replaceAll("__NUMBER__", String(index + 1));

      questionList.insertAdjacentHTML("beforeend", html);
      bindRemoveButtons();
      updateQuestionState();
    });

    tipoOptions.forEach((option) => {
      if (option.disabled) return;
      option.addEventListener("change", syncTypeCards);
    });

    bindRemoveButtons();
    updateQuestionState();
  });
};

if (document.readyState === "loading") {
  document.addEventListener("DOMContentLoaded", initializeUiEnhancements);
} else {
  initializeUiEnhancements();
}

document.addEventListener("turbo:load", initializeUiEnhancements);
