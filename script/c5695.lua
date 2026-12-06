-- WXDi-P13-002 Instigate
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたか対戦相手のデッキの上からカードを８枚トラッシュに置く。その後、あなたのトラッシュから《ディソナアイコン》のシグニを２枚まで対象とし、それらを場に出す。対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをあなたの場にある《ディソナアイコン》のシグニ１体につき－5000する。
local s,id=GetID()
function s.put(g,tp)
  local list={}
  for x in g:Iter() do if x:HasKeyword(EFFECT_RISE) then table.insert(list,1,x) else list[#list+1]=x end end
  for _,x in ipairs(list) do Duel.PutOnField(x,tp) end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return aux.DreamColors(tp)>=3 end)
  -- 대상은 8장을 트래시에 둔 뒤에 고른다(FAQ 2). 덱이 다 떨어져도 끝까지 처리하고 리프레시(FAQ 1).
  -- 두 시그니는 동시에 나온다: 같이 내는 시그니로 【ライズ】 조건을 채울 수 없다(FAQ 3)
  e1:SetOperation(function(e,tp)
    local p=Duel.SelectOption(tp,aux.STR.YOU,aux.STR.OPPONENT)==0 and tp or 1-tp
    local top=Duel.GetDecktopGroup(p,8)
    if top:GetCount()>0 then Duel.SendToTrash(top,REASON_EFFECT) end
    local f=function(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end
    Duel.SetSelectCheck(function(g) return Duel.CanPutAll(g,tp) end)
    local g=Duel.SelectTarget(tp,f,tp,LOCATION_TRASH,0,0,2,nil):Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then s.put(g,tp) end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    local n=Duel.GetMatchingGroup(f,tp,LOCATION_SIGNI,0,nil):GetCount()
    if tc and n>0 then aux.AddPower(e,tc,-5000*n) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
