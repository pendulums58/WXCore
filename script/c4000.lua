-- WX25-P2-034 コード・ピルルク・APEX2
-- 【グロウ】青かつ黒のルリグ
-- 【自】《自分ターン》《ターン１回》：あなたがスペルを使用したとき、あなたの場に＜電機＞のシグニがある場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
-- 【起】《ゲーム１回》カタルシス《青×0》：あなたのトラッシュからコストの合計が２以下のスペル１枚を対象とし、それをコストを支払わずに使用する。
local s,id=GetID()
local function denki(tp) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_DENKI),tp,LOCATION_SIGNI,0,nil):GetCount()>0 end
function s.initial_effect(c)
  -- 【グロウ】 조건: 지금 센터 루리그가 青かつ黒
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_GROW_PROC)
  e0:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
      local x=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
      return x and x:IsColor(COLOR_BLUE) and x:IsColor(COLOR_BLACK)
    end
  end)
  c:RegisterEffect(e0)
  -- 스펠을 쓰면 늘 발동(＜電機＞는 처리할 때 본다, FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_USE_CARD)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep) local x=eg:GetFirst() return Duel.GetTurnPlayer()==tp and ep==tp and x and x:IsType(TYPE_SPELL) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if denki(tp) then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if denki(tp) and tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end
  end)
  c:RegisterEffect(e1)
  -- 적힌 코스트 합계 2 이하. 늘어난 사용 코스트는 낸다(FAQ 3·4)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_SPELL) and x:GetCostTotal()<=2 end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.UseFree(tc,tp) end
  end)
  c:RegisterEffect(e2)
end
