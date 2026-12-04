-- WXDi-P04-004 DEATH DECK (ピース)
-- 【使用条件】あなたの場に黒のルリグが２体以上いる
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－12000する。その後、以下の２つからあなたのトラッシュにあるカード１０枚につき１つを選ぶ。
-- ①あなたのトラッシュからあなたのセンタールリグと共通する色を持つシグニを２枚まで対象とし、それらを手札に加える。
-- ②対戦相手のデッキの上からカードを１０枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_BLACK) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>=2
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then aux.AddPower(e,tc,-12000) end  -- [まで] ターン終了時まで
    -- 처리에 들어간 뒤 센다(코스트로 낸 에나도, FAQ 1). 같은 모드는 두 번 고를 수 없다(FAQ 2)
    local n=math.min(2,Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()//10)
    if n==0 then return end
    local modes=Duel.SelectModes(tp,n,n,aux.Stringid(id,0),aux.Stringid(id,1))
    for _,m in ipairs(modes) do
      if m==0 then
        local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
        local col=lc and lc:GetColor() or 0
        local g=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()&col~=0 end,tp,LOCATION_TRASH,0,0,2,nil)
        if g:GetCount()>0 then Duel.SendToHand(g) end
      else
        local g=Duel.GetDecktopGroup(1-tp,10)
        if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
      end
    end
  end)
  c:RegisterEffect(e1)
end
