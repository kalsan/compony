RSpec.describe Compony::ManageIntentsDsl do
  # Builds a component class with the given exposed_intents block, inheriting from `parent`, and returns its built intents.
  def comp_class(parent = Compony::Component, &intents_block)
    Class.new(parent) do
      setup do
        exposed_intents(&intents_block) if intents_block
      end
    end
  end

  def intents_of(klass)
    klass.new.exposed_intents
  end

  let(:parent) do
    comp_class do
      add :index, :users, name: :index
      add :new, :users, name: :new
    end
  end

  it 'exposes intents in the order they were added' do
    expect(intents_of(parent).map(&:name)).to eq(%i[index new])
  end

  it 'inserts an intent before another one' do
    child = comp_class(parent) { add :show, :users, name: :show, before: :new }
    expect(intents_of(child).map(&:name)).to eq(%i[index show new])
  end

  it 'replaces an intent of the same name in place, taking the new options' do
    child = comp_class(parent) { add :index, :users, name: :index, label: 'Everyone' }
    intents = intents_of(child)
    expect(intents.map(&:name)).to eq(%i[index new])
    expect(intents.first.label).to eq('Everyone')
  end

  it 'moves a replaced intent when before: is given' do
    child = comp_class(parent) { add :new, :users, name: :new, before: :index }
    expect(intents_of(child).map(&:name)).to eq(%i[new index])
  end

  it 'removes an intent by symbol or string and ignores unknown names' do
    child = comp_class(parent) do
      remove :index
      remove 'new'
      remove :unknown
    end
    expect(intents_of(child)).to eq([])
  end

  it 'skips an intent whose component does not exist' do
    klass = comp_class do
      add :frobnicate, :users
      add :index, :users, name: :index
    end
    expect(intents_of(klass).map(&:name)).to eq(%i[index])
  end
end
