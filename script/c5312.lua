-- WXDi-P06-066 羅原　ミルルン//メモリア
-- 【出】：このターン、あなたが次にスペルを使用する場合、その使用コストに含まれるエナコスト１つを選んで代わりに《無》として支払ってもよい。（例えば《青》《青》《赤》の場合、《青》《青》《無》か《青》《赤》《無》として支払える）
-- 【起】《ターン１回》《無》：対戦相手のトラッシュからスペル１枚を対象とし、それを使用する。このターン、それがチェックゾーンから別の領域に移動される場合、代わりにゲームから除外される。
local s,id=GetID()
function s.initial_effect(c)
  -- 근사: 다음 스펠의 색 코스트 하나를 《無》로 내는 것은 아직 코어에 없다(발동만 하고 아무것도 하지 않는다)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function() end)
  c:RegisterEffect(e1)
  -- 상대는 컷인할 수 있다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_SPELL) end,tp,0,LOCATION_TRASH,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [の間] 「このターン」 체크 존을 떠나면 대신 제외
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_MOVE_REDIRECT)
    e1:SetTargetRange(1,1)
    e1:SetValue(function(e2,y,from) if y==tc and from==LOCATION_CHECK then return LOCATION_EXCLUDE end end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
    Duel.UseFree(tc,tp)
  end)
  c:RegisterEffect(e2)
end
