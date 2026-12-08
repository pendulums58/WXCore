-- WX26-P1-049 アンリミテッドグロウ！
-- あなたのセンタールリグがレベル３以上の場合、あなたのレベル２のアシストルリグ１体はあなたのルリグデッキのレベル３のルリグ１枚にグロウする。そうした場合、このゲームの間、あなたのセンタールリグのリミットを＋１する。このゲームの間、この効果でグロウしたルリグはアシストルリグになり、そのルリグの【起】能力のコストで自身をダウンできない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    local cl=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if not cl or cl:GetLevel()<3 then return end
    local ld=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) and not x:IsType(TYPE_ASSIST_LRIG) and x:GetLevel()==3 end,tp,LOCATION_LDECK,0,nil)
    local as=Duel.GetMatchingGroup(function(a)
      if a:GetLevel()~=2 then return false end
      return ld:Filter(function(n) return Duel.CanGrowAssistToMain(a,n,tp) end,nil):GetCount()>0
    end,tp,LOCATION_ASSIST,0,nil)
    if as:GetCount()==0 then return end
    local a=Duel.SelectCards(tp,as,1,1):GetFirst()
    if not a then return end
    local cands=ld:Filter(function(n) return Duel.CanGrowAssistToMain(a,n,tp) end,nil)
    local n=Duel.SelectCards(tp,cands,1,1):GetFirst()
    if not n then return end
    if Duel.GrowAssistToMain(a,n,tp) then
      -- [の間] このゲームの間、あなたのセンタールリグのリミットを＋１する
      local lm=Effect.CreateEffect(e:GetHandler())
      lm:SetType(EFFECT_TYPE_FIELD)
      lm:SetCode(EFFECT_UPDATE_LIMIT)
      lm:SetTargetRange(LOCATION_LRIG,0)
      lm:SetValue(1)
      Duel.RegisterEffect(lm,tp)
      -- [の間] このゲームの間、そのルリグの【起】能力のコストで自身をダウンできない
      local nd=Effect.CreateEffect(e:GetHandler())
      nd:SetType(EFFECT_TYPE_SINGLE)
      nd:SetCode(EFFECT_NO_SELF_DOWN_COST)
      n:RegisterEffect(nd)
    end
  end)
  c:RegisterEffect(e1)
end
