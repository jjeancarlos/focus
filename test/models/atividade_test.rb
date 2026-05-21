require "test_helper"

class AtividadeTest < ActiveSupport::TestCase
  setup do
    @professor = users(:two)
    @outra_professora = users(:four)
    @turma = turmas(:one)
    @outra_turma = turmas(:three)
    @aluno = users(:one)
    @outro_aluno_mesma_turma = users(:three)
    @aluno_outra_turma = users(:five)
  end

  test "validates turma scope consistency" do
    atividade = Atividade.new(
      tipo: "leitura",
      escopo: "turma",
      titulo: "Leitura da turma",
      descricao: "Descrição",
      conteudo: "Texto",
      perguntas: [ { "id" => "leitura_1", "enunciado" => "Pergunta?", "opcoes" => ["A", "B", "C", "D"], "correta_index" => 0 } ],
      xp_base: 20,
      ativo: true,
      professor: @professor
    )

    assert_not atividade.valid?
    assert_includes atividade.errors[:turma], "é obrigatória"
  end

  test "validates individual activity student belongs to turma" do
    atividade = Atividade.new(
      tipo: "desafio",
      escopo: "individual",
      titulo: "Desafio individual",
      descricao: "Descrição",
      conteudo: "Texto",
      perguntas: [ { "id" => "desafio_1", "enunciado" => "Monte", "palavras" => ["eu", "leio"], "ordem_correta" => ["eu", "leio"] } ],
      xp_base: 20,
      ativo: true,
      professor: @professor,
      turma: @turma,
      aluno: @aluno_outra_turma
    )

    assert_not atividade.valid?
    assert_includes atividade.errors[:aluno], "deve pertencer à turma selecionada"
  end

  test "disponiveis_para includes system turma and own individual activities" do
    leitura_turma = create_turma_activity
    foco_individual = create_individual_activity
    outra_turma = create_other_turma_activity
    individual_outro = create_other_individual_activity

    atividades = Atividade.disponiveis_para(@aluno)

    assert_includes atividades, atividades(:leitura)
    assert_includes atividades, leitura_turma
    assert_includes atividades, foco_individual
    assert_not_includes atividades, outra_turma
    assert_not_includes atividades, individual_outro
  end

  test "disponiveis_para without turma returns only system activities" do
    create_turma_activity
    create_individual_activity

    atividades = Atividade.disponiveis_para(users(:six))

    assert_includes atividades, atividades(:leitura)
    assert_equal [atividades(:leitura), atividades(:foco), atividades(:desafio)].sort_by(&:id), atividades.sort_by(&:id)
  end

  test "sorteada_para only selects available records" do
    foco_individual = create_individual_activity
    selecionadas = Array.new(20) { Atividade.sorteada_para("foco", aluno: @aluno) }

    assert selecionadas.all? { |atividade| [atividades(:foco), foco_individual].include?(atividade) }
  end

  private

    def create_turma_activity
      Atividade.create!(
        tipo: "leitura",
        escopo: "turma",
        professor: @professor,
        turma: @turma,
        titulo: "Leitura da turma A",
        descricao: "Missão criada para toda a turma A",
        conteudo: "A turma estudou um texto sobre amizade e cooperação.",
        perguntas: [ { "id" => "leitura_turma_1", "enunciado" => "Sobre o que fala o texto?", "opcoes" => ["Amizade", "Trânsito", "Esporte", "Chuva"], "correta_index" => 0 } ],
        xp_base: 35,
        ativo: true
      )
    end

    def create_individual_activity
      Atividade.create!(
        tipo: "foco",
        escopo: "individual",
        professor: @professor,
        turma: @turma,
        aluno: @aluno,
        titulo: "Foco individual da aluna um",
        descricao: "Missão criada só para a aluna um",
        imagem_url: "sala_aula.jpeg",
        perguntas: [ { "id" => "foco_individual_1", "tempo_exibicao" => 1, "imagem_url" => "sala_aula.jpeg", "enunciado" => "Qual objeto aparece primeiro?", "opcoes" => ["Um livro", "Uma árvore", "Um carro", "Um sapato"], "correta_index" => 0 } ],
        xp_base: 45,
        ativo: true
      )
    end

    def create_other_turma_activity
      Atividade.create!(
        tipo: "leitura",
        escopo: "turma",
        professor: @outra_professora,
        turma: @outra_turma,
        titulo: "Leitura da outra professora",
        descricao: "Missão para outra turma",
        conteudo: "Texto que não deve aparecer para a turma A.",
        perguntas: [ { "id" => "leitura_outra_turma_1", "enunciado" => "Quem deve ver esta atividade?", "opcoes" => ["Turma C", "Turma A", "Turma B", "Ninguém"], "correta_index" => 0 } ],
        xp_base: 30,
        ativo: true
      )
    end

    def create_other_individual_activity
      Atividade.create!(
        tipo: "desafio",
        escopo: "individual",
        professor: @professor,
        turma: @turma,
        aluno: @outro_aluno_mesma_turma,
        titulo: "Desafio do aluno três",
        descricao: "Missão individual do outro aluno da turma",
        conteudo: "Organize as palavras.",
        perguntas: [ { "id" => "desafio_outro_1", "tempo_ideal" => 10, "enunciado" => "Monte a frase", "palavras" => ["Eu", "consigo", "aprender"], "ordem_correta" => ["Eu", "consigo", "aprender"] } ],
        xp_base: 55,
        ativo: true
      )
    end
end
