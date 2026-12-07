-- WX25-P3-009 ブラック・ディストラクト
-- あなたのトラッシュからあなたのセンタールリグと共通する色を持つシグニを３枚まで対象とし、それらを手札に加える。
-- 《リコレクトアイコン》［４枚以上］その後、追加でエクシード３を支払ってもよい。そうした場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－30000する。このターンと次のターンの間、対戦相手は自分の、シグニとスペルの効果によってシグニを新たに場に出せない。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
local function common(x,lc)
  if not lc then return false end
  for _,k in ipairs(COLORS) do if x:IsColor(k) and lc:IsColor(k) then return true end end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and common(x,lc) end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
    if not recollect(tp,4) or not aux.PayExceed(tp,3) then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then aux.AddPower(e,tc,-30000) end
    -- [の間] このターンと次のターンの間. 입れ替え도 막힌다(FAQ 1)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_PUT_NONHAND)
    e1:SetTargetRange(0,1)
    e1:SetValue(2)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
