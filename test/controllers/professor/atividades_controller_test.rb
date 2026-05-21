require "test_helper"

class Professor::AtividadesControllerTest < ActionDispatch::IntegrationTest
  include SessionTestHelper

  setup do
    @professor = users(:two)
    @outra_professora = users(:four)
    @turma = turmas(:one)
    @outra_turma = turmas(:three)
    @aluno = users(:one)
    @atividade_turma = Atividade.create!(
      tipo: "leitura",
      escopo: "turma",
      professor: @professor,
      turma: @turma,
      titulo: "Leitura da turma",
      descricao: "Descrição original",
      conteudo: "Texto base",
      perguntas: [ { "id" => "leitura_turma_1", "enunciado" => "Qual é o tema?", "opcoes" => ["Amizade", "Esporte", "Férias", "Chuva"], "correta_index" => 0 } ],
      xp_base: 25,
      ativo: true
    )
    @atividade_individual = Atividade.create!(
      tipo: "foco",
      escopo: "individual",
      professor: @professor,
      turma: @turma,
      aluno: @aluno,
      titulo: "Foco individual",
      descricao: "Descrição original",
      imagem_url: "sala_aula.jpeg",
      perguntas: [ { "id" => "foco_individual_1", "tempo_exibicao" => 1, "imagem_url" => "sala_aula.jpeg", "enunciado" => "Qual objeto aparece primeiro?", "opcoes" => ["Um livro", "Uma árvore", "Um carro", "Um sapato"], "correta_index" => 0 } ],
      xp_base: 45,
      ativo: true
    )
    @atividade_outra_professora = Atividade.create!(
      tipo: "leitura",
      escopo: "turma",
      professor: @outra_professora,
      turma: @outra_turma,
      titulo: "Leitura de outra professora",
      descricao: "Descrição",
      conteudo: "Texto",
      perguntas: [ { "id" => "leitura_outra_1", "enunciado" => "Quem vê?", "opcoes" => ["Turma C", "Turma A", "Turma B", "Ninguém"], "correta_index" => 0 } ],
      xp_base: 20,
      ativo: true
    )
    sign_in_as(@professor)
  end

  test "creates turma activity" do
    assert_difference("Atividade.count", 1) do
      post professor_turma_atividades_path(@turma), params: {
        atividade: {
          tipo: "leitura",
          titulo: "Nova leitura",
          descricao: "Descrição da missão",
          conteudo: "Texto base",
          xp_base: 25,
          ativo: "1",
          perguntas_form: {
            "0" => {
              enunciado: "Qual é a ideia principal?",
              opcoes: ["Amizade", "Esporte", "Férias", "Chuva"],
              correta_index: "0"
            }
          }
        }
      }
    end

    atividade = Atividade.order(:id).last
    assert_redirected_to professor_turma_path(@turma)
    assert_equal "turma", atividade.escopo
    assert_equal @professor.id, atividade.professor_id
    assert_equal @turma.id, atividade.turma_id
    assert_nil atividade.aluno_id
  end

  test "creates individual challenge activity preserving typed order" do
    assert_difference("Atividade.count", 1) do
      post professor_turma_aluno_atividades_path(@turma, @aluno), params: {
        atividade: {
          tipo: "desafio",
          titulo: "Desafio individual",
          descricao: "Descrição da missão",
          conteudo: "Organize as palavras",
          xp_base: 30,
          ativo: "1",
          perguntas_form: {
            "0" => {
              enunciado: "Monte a frase",
              palavras_texto: "eu, adoro, ler"
            }
          }
        }
      }
    end

    atividade = Atividade.order(:id).last
    assert_redirected_to professor_turma_aluno_path(@turma, @aluno)
    assert_equal "individual", atividade.escopo
    assert_equal ["eu", "adoro", "ler"], atividade.perguntas.first["ordem_correta"]
  end

  test "updates own activity" do
    patch professor_atividade_path(@atividade_turma), params: {
      atividade: {
        titulo: "Leitura atualizada",
        descricao: "Nova descrição",
        conteudo: "Novo texto",
        xp_base: 40,
        ativo: "1",
        perguntas_form: {
          "0" => {
            id: "leitura_turma_1",
            enunciado: "Qual é o tema?",
            opcoes: ["Amizade", "Esporte", "Férias", "Chuva"],
            correta_index: "0"
          }
        }
      }
    }

    assert_redirected_to professor_turma_path(@turma)
    assert_equal "Leitura atualizada", @atividade_turma.reload.titulo
  end

  test "destroys own activity" do
    assert_difference("Atividade.count", -1) do
      delete professor_atividade_path(@atividade_individual)
    end

    assert_redirected_to professor_turma_aluno_path(@turma, @aluno)
  end

  test "cannot edit another professors activity" do
    get edit_professor_atividade_path(@atividade_outra_professora)

    assert_response :not_found
  end

  test "blocks non professor" do
    sign_out
    sign_in_as(users(:one))

    get new_professor_turma_atividade_path(@turma, tipo: "leitura")

    assert_redirected_to root_path
  end
end
