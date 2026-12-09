from pathlib import Path
import unittest


SCRIPT = Path(__file__).parents[1] / "roblox/StarterCharacterScripts/R6RealisticWalk.client.lua"
SOURCE = SCRIPT.read_text(encoding="utf-8")


class R6WalkScriptChecks(unittest.TestCase):
    def test_requires_r6_and_all_six_expected_joints(self):
        self.assertIn("Enum.HumanoidRigType.R6", SOURCE)
        for joint in (
            '"RootJoint"',
            '"Neck"',
            '"Left Shoulder"',
            '"Right Shoulder"',
            '"Left Hip"',
            '"Right Hip"',
        ):
            with self.subTest(joint=joint):
                self.assertIn(joint, SOURCE)

    def test_walk_cycle_accounts_for_backward_direction(self):
        self.assertIn("localMove.Z > 0.12", SOURCE)
        self.assertIn("backward and -1 or 1", SOURCE)
        self.assertIn("local stride = math.sin(phase)", SOURCE)

    def test_yields_to_non_walk_states_and_action_animations(self):
        for state in ("Jumping", "Freefall", "Climbing", "Swimming", "Seated"):
            with self.subTest(state=state):
                self.assertIn(f"HumanoidStateType.{state}", SOURCE)
        for priority in ("Action", "Action2", "Action3", "Action4"):
            with self.subTest(priority=priority):
                self.assertIn(f"Enum.AnimationPriority.{priority}", SOURCE)

    def test_emits_custom_animation_version_marker(self):
        self.assertIn("custom procedural R6 animation v2 loaded", SOURCE)

    def test_supports_character_scripts_and_persistent_player_scripts(self):
        self.assertIn("script.Parent:IsA(\"Model\")", SOURCE)
        self.assertIn("player.CharacterAdded:Connect(startCharacter)", SOURCE)
        self.assertIn("character:WaitForChild(\"Humanoid\", 10)", SOURCE)

    def test_render_binding_is_cleaned_up(self):
        self.assertIn("RunService:BindToRenderStep", SOURCE)
        self.assertIn("RunService:UnbindFromRenderStep", SOURCE)
        self.assertIn("script.Destroying:Connect(stop)", SOURCE)
        self.assertIn("humanoid.Died:Connect(cleanup)", SOURCE)

    def test_has_no_external_asset_dependency(self):
        self.assertNotIn("AnimationId", SOURCE)
        self.assertNotIn("rbxassetid://", SOURCE)


if __name__ == "__main__":
    unittest.main()
