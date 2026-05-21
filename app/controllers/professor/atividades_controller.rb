class Professor::AtividadesController < ApplicationController
  before_action :require_professor
  before_action :set_turma, only: %i[new create]
  before_action :set_aluno, only: %i[new create]
  before_action :set_atividade, only: %i[edit update destroy]
  before_action :prepare_form_state, only: %i[new create edit update]

  def new
    @atividade = build_atividade_for_context
  end

  def create
    @atividade = build_atividade_for_context
    assign_attributes_from_params(@atividade)
    @perguntas_form_data = permitted_perguntas_form_data

    if normalize_questions(@atividade) && @atividade.save
      redirect_to redirect_path_for(@atividade), notice: success_message_for(@atividade)
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    assign_attributes_from_params(@atividade)
    @perguntas_form_data = permitted_perguntas_form_data

    if normalize_questions(@atividade) && @atividade.save
      redirect_to redirect_path_for(@atividade), notice: "Atividade atualizada com sucesso."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    redirect_path = redirect_path_for(@atividade)
    @atividade.destroy
    redirect_to redirect_path, notice: "Atividade excluída com sucesso."
  end

  private

    def build_atividade_for_context
      Atividade.new(
        professor: Current.user,
        turma: @turma,
        aluno: @aluno,
        escopo: @aluno.present? ? "individual" : "turma",
        ativo: true,
        tipo: selected_tipo
      )
    end

    def assign_attributes_from_params(atividade)
      atividade.assign_attributes(atividade_params.except(:tipo))
      atividade.tipo = selected_tipo if atividade.new_record?
      atividade.imagem_url = first_question_image_url if selected_tipo == "foco"
      atividade.professor = Current.user if atividade.new_record?
      atividade.turma = @turma if @turma.present?
      atividade.aluno = @aluno if @aluno.present?
      atividade.escopo = @aluno.present? ? "individual" : "turma"
    end

    def normalize_questions(atividade)
      atividade.perguntas = Atividades::PerguntasBuilder.call(tipo: atividade.tipo, perguntas_form: permitted_perguntas_form_data)
      atividade.imagem_url = atividade.perguntas.first["imagem_url"] if atividade.tipo == "foco"
      true
    rescue Atividades::PerguntasBuilder::Error => e
      atividade.errors.add(:base, e.message)
      false
    end

    def prepare_form_state
      @tipo_editavel = action_name == "new"
      @available_tipo_options = [
        ["Leitura", "leitura", "fa-solid fa-book-open", "Questões de compreensão com alternativas."],
        ["Foco", "foco", "fa-solid fa-bullseye", "Perguntas com imagem e atenção visual."],
        ["Desafio", "desafio", "fa-solid fa-puzzle-piece", "Palavras para ordenar na sequência correta."]
      ]
      @perguntas_form_data = if defined?(@atividade) && @atividade&.persisted?
        Atividades::PerguntasBuilder.form_data_for(@atividade)
      else
        [Atividades::PerguntasBuilder.default_form_question_for(selected_tipo)]
      end
    end

    def set_turma
      turma_id = params[:turma_id] || @atividade&.turma_id
      return unless turma_id.present?

      @turma = Turma.find_by!(id: turma_id, professor_id: Current.user.id)
    end

    def set_aluno
      aluno_id = params[:aluno_id]
      return unless aluno_id.present?

      @aluno = @turma.alunos.find(aluno_id)
    end

    def set_atividade
      @atividade = Atividade.find_by!(id: params[:id], professor_id: Current.user.id)
      @turma = @atividade.turma
      @aluno = @atividade.aluno
    end

    def selected_tipo
      @selected_tipo ||= begin
        tipo = atividade_params[:tipo].presence || @atividade&.tipo.presence || params[:tipo].presence || "leitura"
        Atividade::TIPOS.include?(tipo) ? tipo : "leitura"
      end
    end

    def atividade_params
      params.fetch(:atividade, {}).permit(:titulo, :descricao, :conteudo, :xp_base, :ativo, :tipo)
    end

    def permitted_perguntas_form_data
      perguntas = params.dig(:atividade, :perguntas_form)
      return {} if perguntas.blank?

      case perguntas
      when ActionController::Parameters
        perguntas.permit!.to_h
      else
        perguntas
      end
    end

    def first_question_image_url
      perguntas = permitted_perguntas_form_data
      items = if perguntas.respond_to?(:values)
        perguntas.values
      else
        Array(perguntas)
      end

      items.each do |item|
        imagem = if item.respond_to?(:[])
          item["imagem_url"] || item[:imagem_url]
        end
        return imagem.to_s.strip if imagem.present?
      end

      nil
    end

    def redirect_path_for(atividade)
      return professor_turma_aluno_path(atividade.turma, atividade.aluno) if atividade.escopo == "individual"

      professor_turma_path(atividade.turma)
    end

    def success_message_for(atividade)
      return "Atividade individual criada com sucesso." if atividade.escopo == "individual"

      "Atividade da turma criada com sucesso."
    end

    def require_professor
      redirect_to root_path, alert: "Quase lá! Esta área é exclusiva para professores." unless Current.user&.professor?
    end
end
