---
name: hancom-hwp
description: Windows 로컬 한컴오피스 한글 COM으로 HWP/HWPX 원본 양식을 유지하며 본문 및 표 셀 문구를 수정하고 별도 저장, 재열기 검증, PDF 출력할 때 사용한다.
---

# 한글 양식 편집

Windows 대화형 세션에서 설치된 한글과 PowerShell을 사용한다. 스킬 폴더의 scripts/Edit-Hwp.ps1을 실행한다. 작업 경로는 절대 경로로 전달한다. 한글의 파일 접근 확인창이 뜨면 대상 경로를 확인하고 사용자에게 승인을 요청한다. 보안 설정을 변경하거나 다른 한글 프로세스를 종료하지 않는다.

1. 원본에서 대상 문구와 셀 위치를 확인한다. HWPX는 ZIP의 Contents/section*.xml에서 tc, cellAddr, cellSpan, t를 확인할 수 있다. HWP는 새 HWPFrame.HwpObject로 Open 후 GetTextFile('TEXT','')로 읽고 finally에서 Clear(1), Quit()으로 정리한다. 민감한 문서 전체를 로그에 남기지 않는다.
2. 문서에서 한 번만 등장하는 기존 문자열이나 표식을 찾아 UTF-8 JSON 배열로 작성한다. 항목은 순서대로 적용된다. 아래 예시는 본문과 표 셀을 수정한다.

```json
[{"find":"[[title]]","replace":"신청서"},{"find":"[[name]]","replace":"홍길동"},{"find":"Pending","replace":"완료"}]
```

3. 같은 확장자의 새 파일명을 선택한다. PDF는 결과와 같은 이름으로 생성된다. 필요 없으면 -Pdf를 생략한다.

```powershell
& "$HOME\.codex\skills\hancom-hwp\scripts\Edit-Hwp.ps1" -Source 'C:\work\form.hwpx' -Destination 'C:\work\result.hwpx' -Changes 'C:\work\changes.json' -Pdf
```

4. 스크립트는 원본을 열어 AllReplace로 수정하고 SaveAs 후 Clear와 Open으로 전체 추출 텍스트와 쪽수를 비교한다. PDF 헤더 및 원본 SHA-256도 확인한다. 실패 시 남은 출력은 미검증으로 취급하고 다른 이름으로 재시도한다.
5. 양식 보존을 확인하려면 원본과 결과 PDF를 비교한다. 같은 위치의 표 테두리, 셀별 내용, 줄바꿈, 글꼴, 잘림을 확인한다. HWPX는 cellSz와 cellSpan도 비교한다. 검증한 범위와 미확인 부분을 보고한다.

## 표 좌표 편집

예시 이름이나 날짜를 사용자 정보로 간주하지 않는다. 고정 문구와 예시 값을 구분한다. 중복 문구나 빈칸에는 scripts/Edit-Cells.ps1에 -Source, -Destination, -Changes를 전달한다. PDF는 자동 생성된다. Python 경로는 -Python으로 지정한다. README.md의 지원 범위를 확인한다.

표·행·열은 1부터 센다. examples/cells.json 형식으로 expected에 기존 셀 전체 문자열을, value에 새 문자열을 지정한다. 혼합 서식은 피한다. 파란 예시는 styleRow로 같은 열의 일반 행 스타일을 적용한다. 여러 줄 예시 삭제 시 표가 줄어들면 원본 높이를 측정해 행의 각 셀에 height를 HWPUNIT로 지정한다. 좌표 검증 실패 시 결과를 제출하지 않는다. 임시 사본이나 개인정보를 공개 저장소에 넣지 않는다.
