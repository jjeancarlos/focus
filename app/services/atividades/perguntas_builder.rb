module Atividades
  class PerguntasBuilder
    class Error < StandardError; end

    def self.call(...)
      new(...).call
    end

    def self.form_data_for(atividade)
      atividade.perguntas.map do |pergunta|
        case atividade.tipo
        when "desafio"
          {
            "id" => pergunta["id"].to_s,
            "enunciado" => pergunta["enunciado"].to_s,
            "palavras_texto" => Array(pergunta["ordem_correta"].presence || pergunta["palavras"]).join(", ")
          }
        when "foco"
          {
            "id" => pergunta["id"].to_s,
            "enunciado" => pergunta["enunciado"].to_s,
            "imagem_url" => pergunta["imagem_url"].presence || atividade.imagem_url.to_s,
            "opcoes" => normalize_options_for_form(pergunta["opcoes"]),
            "correta_index" => pergunta["correta_index"].to_i
          }
        else
          {
            "id" => pergunta["id"].to_s,
            "enunciado" => pergunta["enunciado"].to_s,
            "opcoes" => normalize_options_for_form(pergunta["opcoes"]),
            "correta_index" => pergunta["correta_index"].to_i
          }
        end
      end.presence || [ default_form_question_for(atividade.tipo) ]
    end

    def self.default_form_question_for(tipo)
      case tipo
      when "desafio"
        {
          "id" => "",
          "enunciado" => "",
          "palavras_texto" => ""
        }
      when "foco"
        {
          "id" => "",
          "enunciado" => "",
          "imagem_url" => "",
          "opcoes" => Array.new(4, ""),
          "correta_index" => 0
        }
      else
        {
          "id" => "",
          "enunciado" => "",
          "opcoes" => Array.new(4, ""),
          "correta_index" => 0
        }
      end
    end

    def self.normalize_options_for_form(options)
      normalized = Array(options).map(&:to_s)
      normalized.fill("", normalized.length...4).first(4)
    end

    def initialize(tipo:, perguntas_form:)
      @tipo = tipo.to_s
      @perguntas_form = perguntas_form
    end

    def call
      raise Error, "Escolha um tipo de atividade válido." unless Atividade::TIPOS.include?(tipo)

      perguntas = normalized_form_items.map.with_index(1) do |pergunta, index|
        case tipo
        when "desafio"
          build_desafio(pergunta, index)
        when "foco"
          build_foco(pergunta, index)
        else
          build_leitura(pergunta, index)
        end
      end

      raise Error, "Adicione pelo menos uma pergunta." if perguntas.empty?

      perguntas
    end

    private

      attr_reader :tipo, :perguntas_form

      def normalized_form_items
        items = case perguntas_form
        when ActionController::Parameters
          perguntas_form.to_unsafe_h.values
        when Hash
          perguntas_form.values
        when Array
          perguntas_form
        else
          []
        end

        items.map do |item|
          item.respond_to?(:to_unsafe_h) ? item.to_unsafe_h : item.to_h
        end.reject do |item|
          item.values.all? { |value| value.is_a?(Array) ? value.all?(&:blank?) : value.to_s.strip.blank? }
        end
      end

      def build_leitura(pergunta, index)
        opcoes = normalize_opcoes(pergunta["opcoes"] || pergunta[:opcoes])
        correta_index = normalize_correta_index(pergunta["correta_index"] || pergunta[:correta_index], opcoes.length)

        {
          "id" => normalized_id(pergunta, index),
          "enunciado" => required_text(pergunta, :enunciado, "Escreva o enunciado da pergunta #{index}."),
          "opcoes" => opcoes,
          "correta_index" => correta_index
        }
      end

      def build_foco(pergunta, index)
        build_leitura(pergunta, index).merge(
          "imagem_url" => required_text(pergunta, :imagem_url, "Adicione a imagem da pergunta #{index}."),
          "tempo_exibicao" => 8
        )
      end

      def build_desafio(pergunta, index)
        palavras = (pergunta["palavras_texto"] || pergunta[:palavras_texto]).to_s.split(",").map(&:strip).reject(&:blank?)
        raise Error, "Adicione pelo menos duas palavras na pergunta #{index}." if palavras.size < 2

        {
          "id" => normalized_id(pergunta, index),
          "enunciado" => required_text(pergunta, :enunciado, "Escreva a instrução da pergunta #{index}."),
          "palavras" => palavras,
          "ordem_correta" => palavras,
          "tempo_ideal" => 30
        }
      end

      def normalize_opcoes(opcoes)
        normalized = Array(opcoes).map { |opcao| opcao.to_s.strip }
        raise Error, "Cada pergunta precisa ter exatamente 4 opções." unless normalized.length == 4 && normalized.none?(&:blank?)

        normalized
      end

      def normalize_correta_index(value, size)
        index = value.to_i
        raise Error, "Escolha a alternativa correta." unless index.between?(0, size - 1)

        index
      end

      def normalized_id(pergunta, index)
        provided = pergunta["id"].presence || pergunta[:id].presence
        provided.to_s.presence || "#{tipo}_#{index}"
      end

      def required_text(pergunta, key, message)
        value = pergunta[key.to_s].presence || pergunta[key].presence
        raise Error, message if value.blank?

        value.to_s.strip
      end
  end
end
