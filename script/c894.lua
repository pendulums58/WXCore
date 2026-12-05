-- WXDi-P11-051 融合の儀　タウィル//メモリア
-- 【常】：あなたの場に《融合の儀　ウムル//メモリア》があるかぎり、このシグニとあなたの《融合の儀　ウムル//メモリア》のパワーを＋4000する。
-- 【起】このシグニと《融合の儀　ウムル//メモリア》１体を場からトラッシュに置く：あなたの手札から白か黒のシグニ１枚を場に出す。
-- 【常】：このカードの上にある《融合せし極門　ウトゥルス//メモリア》は「【自】：このシグニがアタックしたとき、あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、それを手札に加える。」を得る。
local s,id=GetID()
s.PARTNER=900
function s.partner(x) return x:IsSigni() and x:IsCardName(s.PARTNER) end
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x==e:GetHandler() or s.partner(x) end)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(s.partner,e:GetHandlerPlayer(),LOCATION_SZONE,0,nil):GetCount()>0 end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  -- 장의 시그니만 코스트로(아래 카드·【チャーム】은 아니다, FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(s.partner,tp,LOCATION_SZONE,0,nil)
    if chk==0 then return g:GetCount()>0 end
    local pair=Duel.SelectCards(tp,g,1,1)
    pair:AddCard(e:GetHandler())
    Duel.SendToTrash(pair,REASON_COST)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and (x:IsColor(COLOR_WHITE) or x:IsColor(COLOR_BLACK)) end,tp,LOCATION_HAND,0,nil)
    if g:GetCount()==0 then return end
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e2)
  -- 이 카드가 아래에 있을 때 위의 《融合せし極門　ウトゥルス//メモリア》에 준다
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Ability(id,2))
  g:SetCode(EVENT_ATTACK)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  g:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EFFECT_GRANT)
  e3:SetRange(LOCATION_UNDER)
  e3:SetTargetRange(LOCATION_SZONE,0)
  e3:SetTarget(function(e,x) return x==e:GetHandler():GetHost() and x:IsCardName(5606) end)
  e3:SetLabelObject(g)
  c:RegisterEffect(e3)
end
