class Atividade < ApplicationRecord
  TIPOS = %w[leitura foco desafio].freeze
  ESCOPOS = %w[sistema turma individual].freeze

  belongs_to :professor, class_name: "User", optional: true
  belongs_to :turma, optional: true
  belongs_to :aluno, class_name: "User", optional: true

  has_many :tentativas, dependent: :nullify

  scope :ativas, -> { where(ativo: true) }
  scope :por_tipo, ->(tipo) { where(tipo: tipo) }
  scope :do_sistema, -> { where(escopo: "sistema") }
  scope :da_turma, ->(turma_id) { where(escopo: "turma", turma_id: turma_id) }
  scope :do_aluno, ->(aluno_id, turma_id) { where(escopo: "individual", aluno_id: aluno_id, turma_id: turma_id) }
  scope :criadas_por, ->(professor) { where(professor: professor) }

  validates :tipo, presence: true, inclusion: { in: TIPOS }
  validates :escopo, presence: true, inclusion: { in: ESCOPOS }
  validates :titulo, :descricao, presence: true
  validates :xp_base, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :ativo, inclusion: { in: [ true, false ] }
  validates :perguntas, presence: true

  validate :escopo_deve_ser_consistente
  validate :aluno_deve_pertencer_a_turma, if: -> { escopo == "individual" && aluno.present? && turma.present? }

  def self.disponiveis_para(aluno)
    relation = ativas.do_sistema
    return relation if aluno.blank? || aluno.turma_id.blank?

    relation
      .or(ativas.da_turma(aluno.turma_id))
      .or(ativas.do_aluno(aluno.id, aluno.turma_id))
  end

  def self.sorteada_para(tipo, aluno:)
    disponiveis_para(aluno).por_tipo(tipo).order(Arel.sql("RANDOM()")).first
  end

  def tempo_base
    case tipo
    when "foco"
      perguntas.first&.fetch("tempo_exibicao", 8).to_i
    when "desafio"
      perguntas.first&.fetch("tempo_ideal", 30).to_i
    else
      0
    end
  end

  private

    def escopo_deve_ser_consistente
      case escopo
      when "sistema"
        return if professor_id.blank? && turma_id.blank? && aluno_id.blank?

        errors.add(:base, "Atividades do sistema não podem ter professor, turma ou aluno vinculados.")
      when "turma"
        errors.add(:professor, "é obrigatório") if professor.blank?
        errors.add(:turma, "é obrigatória") if turma.blank?
        errors.add(:aluno, "deve ficar em branco") if aluno.present?
      when "individual"
        errors.add(:professor, "é obrigatório") if professor.blank?
        errors.add(:turma, "é obrigatória") if turma.blank?
        errors.add(:aluno, "é obrigatório") if aluno.blank?
      end
    end

    def aluno_deve_pertencer_a_turma
      return if aluno.turma_id == turma_id

      errors.add(:aluno, "deve pertencer à turma selecionada")
    end
end
