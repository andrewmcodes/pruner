require "test_helper"

class BranchesTest < Minitest::Test
  Branch = Struct.new(:name, :deleted) do
    def delete
      self.deleted = true
    end

    def to_s
      name
    end
  end

  def setup
    @keep = Branch.new("main", false)
    @remove = Branch.new("feature", false)
    @local = [@keep, @remove]
  end

  def test_only_confirmed_local_branches_are_deleted
    capture_io { run_pruner([@remove], true) }
    assert @remove.deleted
    refute @keep.deleted
  end

  def test_cancelling_keeps_the_selected_branch
    _, error = capture_io do
      assert_raises(SystemExit) { run_pruner([@remove], false) }
    end
    assert_includes error, "Operation canceled"
    refute @remove.deleted
    refute @keep.deleted
  end

  def test_empty_selection_stops_before_confirmation
    _, error = capture_io do
      assert_raises(SystemExit) { run_pruner([]) }
    end
    assert_includes error, "No selections"
    refute @remove.deleted
    refute @keep.deleted
  end

  private

  def run_pruner(selection, confirm = nil)
    git = Minitest::Mock.new
    branches = Minitest::Mock.new
    git.expect(:branches, branches)
    branches.expect(:local, @local)

    prompt = Minitest::Mock.new
    prompt.expect(:multi_select, selection) { |_, options| options == @local }
    prompt.expect(:yes?, confirm, [String]) unless confirm.nil?

    Pruner::Branches.stub(:git, git) do
      Pruner::Branches.stub(:prompt, prompt) do
        Pruner.start
      end
    end
  ensure
    git.verify
    branches.verify
    prompt.verify
  end
end
