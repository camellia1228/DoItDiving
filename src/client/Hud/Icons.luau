--!strict
-- HUD 아이콘: 크리에이터 스토어 무료 데칼에서 가져온 이미지 ID.
-- (데칼 페이지 ID가 아니라 그 안의 실제 이미지 ID. 출처는 각 줄 주석의 데칼 ID로 찾을 수 있다.)

local function id(n: string): string
	return "rbxassetid://" .. n
end

return {
	Shop = id("114505581952233"), -- 데칼 98363337879339 "Shop Icon"
	Gift = id("114440493073627"), -- 데칼 123818257119451 "Gift Icon"
	Calendar = id("14895349065"), -- 데칼 14895349077 "Outline Calendar Icon"
	Codes = id("7951056020"), -- 데칼 7951056056 "Twitter Code ICon"
	Settings = id("109279812885995"), -- 데칼 125219161559861 "Gear Icon" (반짝이는 만화풍 톱니바퀴)
	Spin = id("133982950020627"), -- 데칼 115449094226845 "Wheel Spinner"
	WheelFace = id("6957932297"), -- 데칼 6957932336 "Spin The Wheel" (8칸, 글씨 없음, 자유 사용) — 룰렛 창 바퀴
	Crown = id("11785574571"), -- 데칼 11785574611 "VIP Crown Icon"
	Coin = id("18885492705"), -- 데칼 18885492728 "Cartoon Cash Icon" (지폐)
	Book = id("127110909372919"), -- 데칼 113745763810297 "Book Icon" (인덱스)
	PawWhite = id("13001190533"), -- 데칼 13001190578 "white paw icon" (ImageColor3 로 색칠해서 씀)
	Wave = id("12702994240"), -- 데칼 12702994262 "wave icon"
	Home = id("29828630"), -- 데칼 29828631 "Home Icon"
}
