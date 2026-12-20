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
	Paw = id("6251243137"), -- 데칼 6251243147 "PawWw"
	Backpack = id("12878997112"), -- 데칼 12878997124 "Inventory Backpack icon"
	Rebirth = id("18367579959"), -- 데칼 18367579979 "Rebirth Icon"
	Codes = id("7951056020"), -- 데칼 7951056056 "Twitter Code ICon"
	Settings = id("111162659278869"), -- 데칼 124980845873880 "Settings Icon (Gear/Cogwheel)"
	Spin = id("133982950020627"), -- 데칼 115449094226845 "Wheel Spinner"
	Quest = id("94133805550395"), -- 데칼 74909719629845 "Quest Icon"
	Crown = id("11785574571"), -- 데칼 11785574611 "VIP Crown Icon"
	Coin = id("18885492705"), -- 데칼 18885492728 "Cartoon Cash Icon" (지폐)
	Book = id("127110909372919"), -- 데칼 113745763810297 "Book Icon" (인덱스)
	PawWhite = id("13001190533"), -- 데칼 13001190578 "white paw icon" (ImageColor3 로 색칠해서 씀)
	Wave = id("12702994240"), -- 데칼 12702994262 "wave icon"
	Home = id("29828630"), -- 데칼 29828631 "Home Icon"
}
