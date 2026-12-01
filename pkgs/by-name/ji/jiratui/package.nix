{
  lib,
  python3,
  fetchFromGitHub,
}:

# let
#   python3o = python3.override {
#     packageOverrides = final: prev: {
#       click = prev.python.pkgs.click.overridePythonAttrs(prev: rec {
#         version = "8.2.1";
#         src = fetchFromGitHub {
#           owner = "pallets";
#           repo = "click";
#           tag = version;
#           hash = "sha256-3FfLKwpfkiGfY2+H2fQoZwLBqfPlV46xw2Bc4YEsyps=";
#         };
#         disabledTests = prev.disabledTests ++ [
#           # https://github.com/pallets/click/issues/2899
#           "test_echo_via_pager"
#         ];
#       });
#     };
#   };
# in python3o.pkgs.buildPythonApplication rec {
python3.pkgs.buildPythonApplication rec {
  pname = "jiratui";
  version = "1.3.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "whyisdifficult";
    repo = "jiratui";
    rev = "v${version}";
    sha256 = "sha256-b5bSMPnqHqpeFDl501gSun7G38OlhV/IMNMYXQT+j/4=";
  };

  build-system = [
    python3.pkgs.uv-build
  ];

  dependencies = with python3.pkgs; [
    click
    httpx
    pyaml
    pydantic-settings
    python-dateutil
    python-json-logger
    textual
    xdg-base-dirs
  ];

  pythonImportsCheck = [
    "jiratui"
  ];

  meta = {
    description = "A Textual User Interface for interacting with Atlassian Jira from your shell";
    homepage = "https://github.com/whyisdifficult/jiratui";
    changelog = "https://github.com/whyisdifficult/jiratui/blob/${src.rev}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ jficz ];
    mainProgram = "jiratui";
  };
}
