# hancom-hwp

Windows 데스크톱 한글을 COM으로 제어하는 Codex 스킬입니다. PowerShell에서도 직접 사용할 수 있습니다. 문서를 로컬에서 처리합니다.

## 설치

한글이 설치된 Windows 대화형 세션과 PowerShell 7을 권장합니다. 표 좌표 편집에는 Python 3.10 이상도 필요합니다.

```powershell
$skill = "$HOME\.codex\skills\hancom-hwp"
git clone https://github.com/platefrog/hancom-hwp.git $skill
python -m pip install -r "$skill\requirements.txt"
```

새 Codex 대화에서 `$hancom-hwp 원본은 보존하고 두 번째 표 3행 2열만 수정한 뒤 PDF로 확인해 줘`처럼 요청하세요. 실제 문서와 변경 목록은 저장소 밖에 두세요.

## 실행 예시

비어 있는 작업 폴더에서 가상 양식을 만듭니다. 한글 접근 확인창에서 경로를 확인하세요.

```powershell
& "$skill\examples\fixture.ps1"
& "$skill\scripts\Edit-Cells.ps1" -Source .\form.HWP -Destination .\result.hwp -Changes "$skill\examples\cells.json"
```

표와 행, 열은 1부터 세며 제목 행도 포함합니다. [예제](examples/cells.json)의 expected는 변경 전 문자열, value는 변경 후 문자열입니다. 빈 문자열로 빈칸을 지정하거나 내용을 지울 수 있습니다. styleRow는 같은 열에서 글자와 문단 스타일을 가져올 행입니다. height는 한글 내부 단위인 HWPUNIT로 지정하는 셀 최소 높이입니다.

본문의 고유 문구는 [SKILL.md](SKILL.md)의 Edit-Hwp.ps1 예제를 사용하세요. 이 경로는 Python이 필요 없습니다.

## 검증과 제한

표 편집은 한글에서 원본 PDF와 임시 HWPX를 만든 뒤 단일 구역의 일반 셀을 수정합니다. 한글에서 결과를 다시 열어 텍스트와 쪽수를 확인하고 PDF의 선 좌표와 표 내용을 비교합니다. PDF 셀 비교에서는 공백과 줄바꿈을 무시합니다. 선이 없거나 여러 쪽에 걸친 표, 병합·중첩 셀, 다중 문단, 필드, 혼합 서식은 지원 범위 밖입니다. 표 인식 차이나 행 높이 변화가 있으면 저장을 중단할 수 있습니다. 최종 PDF와 원본의 글자색, 잘림, 이미지도 직접 확인하세요.

원본은 덮어쓰지 않습니다. COM 오류 시 작업 중인 문서를 저장하고 한글을 정상 종료한 뒤 다시 실행하세요. 보호 문서나 서명된 문서에는 사용하지 마세요.

## 테스트

저장소 루트에서 python -m unittest -v test_cells 명령으로 셀 편집을 검사합니다. Windows 한글 13.0.0.2760에서 예제 HWP와 HWPX 각각에 대해 저장, 재열기, PDF 표 검사를 통과했습니다.
