RSpec.describe Compony::ManageIntentsDsl do
  subject(:dsl) { described_class.new(ordering) }

  let(:ordering) { Compony::NaturalOrdering.new }
  let(:intent_names) { ordering.map(&:payload).map(&:name) }

  it 'adds exposed intents in declaration order' do
    dsl.evaluate do
      add :show, :users
      add :edit, :users
    end

    expect(intent_names).to eq(%i[show_users edit_users])
  end

  it 'supports inserting an intent before an existing intent' do
    dsl.evaluate do
      add :show, :users
      add :edit, :users
      add :index, :users, before: :edit_users
    end

    expect(intent_names).to eq(%i[show_users index_users edit_users])
  end

  it 'replaces an existing intent without moving it by default' do
    dsl.evaluate do
      add :show, :users
      add :edit, :users
      add :show, :users, label: 'Updated show'
    end

    expect(intent_names).to eq(%i[show_users edit_users])
    expect(ordering.first.payload.label).to eq('Updated show')
  end

  it 'removes an intent by symbol or string and ignores unknown names' do
    dsl.evaluate do
      add :show, :users
      add :edit, :users
      remove 'show_users'
      remove :missing_users
    end

    expect(intent_names).to eq(%i[edit_users])
    expect { dsl.evaluate { remove :show_users } }.not_to raise_error
  end
end
