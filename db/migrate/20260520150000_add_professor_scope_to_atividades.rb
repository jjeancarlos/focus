class AddProfessorScopeToAtividades < ActiveRecord::Migration[8.1]
  def change
    change_table :atividades, bulk: true do |t|
      t.references :professor, foreign_key: { to_table: :users }
      t.references :turma, foreign_key: true
      t.references :aluno, foreign_key: { to_table: :users }
      t.string :escopo, null: false, default: "sistema"
    end

    add_index :atividades, :escopo
    add_index :atividades, [ :ativo, :tipo, :escopo ]
    add_index :atividades, [ :turma_id, :ativo, :tipo ]
    add_index :atividades, [ :aluno_id, :turma_id, :ativo, :tipo ], name: "index_atividades_on_aluno_turma_ativo_tipo"
  end
end
