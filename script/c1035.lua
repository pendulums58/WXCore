-- SPK06-01 千差爆別
-- このアーツを使用する際、使用コストとして追加で《赤×2》か《赤×4》を支払ってもよい。
-- 対戦相手のシグニ１体を対象とし、それをバニッシュする。追加で《赤×2》を支払っていた場合、代わりに対戦相手のシグニ２体を対象とし、それらをバニッシュする。追加で《赤×4》を支払っていた場合、代わりに対戦相手のシグニ３体を対象とし、それらをバニッシュする。
-- このゲームの間、あなたの＜レイラ＞が持つコイン技の《ゲーム１回》を《ゲーム２回》にし、あなたが次に使用するコイン技の使用コストは《コイン×1》減る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 선언 때 추가 코스트를 고른다: 0 = 없음, 1 = 《赤×2》, 2 = 《赤×4》
  e1:SetDeclare(function(e,tp)
    local base=Duel.GetUseCost()
    local opts,map={aux.Stringid(id,0)},{0}
    if Duel.CanPayEna(tp,base.."{R}{R}") then opts[#opts+1]=aux.Stringid(id,1) map[#map+1]=1 end
    if Duel.CanPayEna(tp,base.."{R}{R}{R}{R}") then opts[#opts+1]=aux.Stringid(id,2) map[#map+1]=2 end
    local m=#opts>1 and map[Duel.SelectOption(tp,table.unpack(opts))+1] or 0
    e:SetLabel(m)
    if m>0 then Duel.SetUseCost(base..string.rep("{R}",m*2)) end
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=e:GetLabel()+1
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,n,n,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.Banish(g) end
    -- [の間] 「このゲームの間」 그 뒤에 그로우한 ＜レイラ＞도(FAQ 2·3)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_COIN_TECH_TWICE)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(e2,x) return x:IsLrigType(LRIG_LAYLA) end)
    Duel.RegisterEffect(e1,tp)
    -- [の間] 「次に使用するコイン技」 한 번
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_COIN_TECH_COST_DOWN)
    e2:SetTargetRange(1,0)
    e2:SetValue(1)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
